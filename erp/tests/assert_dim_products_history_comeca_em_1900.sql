-- A suposição do modelo é que a primeira versão vale desde 1900-01-01.
-- Se ela começar depois, vendas antigas ficam sem preço vigente.
select
    product_id,
    min(valid_from) as primeira_versao
from {{ ref('dim_products_history') }}
group by product_id
having min(valid_from) > '19000101'