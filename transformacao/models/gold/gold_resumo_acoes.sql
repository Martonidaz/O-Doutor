select
    acao,
    count(*) as consultas,
    sum(dinheiro) as dinheiro_total,
    sum(honra) as honra_total
from {{ ref('silver_consultas') }}
group by acao
