{#-
    Versão T-SQL do teste dbt_utils.mutually_exclusive_ranges.

    Por que existe:
    - O dbt_utils usa comparações como valor de coluna (tipo booleano),
      que o SQL Server não suporta.
    - O tsql_utils 1.2.0 só tem a versão fabric__, que o dbt-sqlserver 1.12
      não herda mais, e ela está incompleta (corrige só o is_last_record).

    Aqui, cada comparação booleana vira case when ... then 1 else 0 end.
    Pode ser removida quando o tsql_utils publicar uma versão sqlserver__ completa.
-#}
{% macro sqlserver__test_mutually_exclusive_ranges(model, lower_bound_column, upper_bound_column, partition_by=None, gaps='allowed', zero_length_range_allowed=False) %}

{% if gaps == 'not_allowed' %}
    {% set allow_gaps_operator = '=' %}
{% elif gaps == 'allowed' %}
    {% set allow_gaps_operator = '<=' %}
{% elif gaps == 'required' %}
    {% set allow_gaps_operator = '<' %}
{% else %}
    {{ exceptions.raise_compiler_error("gaps deve ser 'not_allowed', 'allowed' ou 'required'. Recebido: '" ~ gaps ~ "'") }}
{% endif %}

{% set allow_zero_length_operator = '<=' if zero_length_range_allowed else '<' %}

{% set partition_clause = 'partition by ' ~ partition_by if partition_by else '' %}

with window_functions as (

    select
        {% if partition_by %}
        {{ partition_by }} as partition_by_col,
        {% endif %}
        {{ lower_bound_column }} as lower_bound,
        {{ upper_bound_column }} as upper_bound,

        lead({{ lower_bound_column }}) over (
            {{ partition_clause }}
            order by {{ lower_bound_column }}, {{ upper_bound_column }}
        ) as next_lower_bound,

        case
            when row_number() over (
                {{ partition_clause }}
                order by {{ lower_bound_column }} desc, {{ upper_bound_column }} desc
            ) = 1
            then 1 else 0
        end as is_last_record

    from {{ model }}

),

calc as (

    select
        *,

        -- cada versão precisa começar antes de terminar
        case
            when lower_bound {{ allow_zero_length_operator }} upper_bound then 1
            else 0
        end as is_lower_before_upper,

        -- o fim de uma versão precisa encostar no início da próxima;
        -- a última versão do grupo não tem próxima
        case
            when upper_bound {{ allow_gaps_operator }} next_lower_bound then 1
            when next_lower_bound is null and is_last_record = 1 then 1
            else 0
        end as is_upper_ok_with_next

    from window_functions

)

select *
from calc
where not (is_lower_before_upper = 1 and is_upper_ok_with_next = 1)

{% endmacro %}