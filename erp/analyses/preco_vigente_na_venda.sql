select
    count(*) as itens_vendidos,
    sum(case when dim.product_id is null then 1 else 0 end) as itens_sem_preco_vigente

from {{ ref('fct_sales') }} as fct
left join {{ ref('dim_products_history') }} as dim
    on  dim.product_id = fct.product_id
    and fct.order_date >= dim.valid_from
    and fct.order_date <  dim.valid_to