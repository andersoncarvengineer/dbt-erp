with

snapshot as (

    select * from {{ ref('snp_production__products') }}

),

versions as (

    select
        dbt_scd_id                                  as product_version_id,
        ProductID                                   as product_id,
        Name                                        as product_name,
        cast(ListPrice as decimal(19, 4))           as list_price,
        cast(StandardCost as decimal(19, 4))        as standard_cost,

        case
            when row_number() over (
                partition by ProductID order by dbt_valid_from
            ) = 1
            then cast('19000101' as datetime2)
            else dbt_valid_from
        end                                         as valid_from,

        coalesce(dbt_valid_to, cast('99991231' as datetime2)) as valid_to,

        case when dbt_valid_to is null then 1 else 0 end      as is_current

    from snapshot

)

select * from versions