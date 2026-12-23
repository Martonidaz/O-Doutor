select distinct
    id_evento,
    cast(dia as integer) as dia,
    trim(paciente) as paciente,
    lower(acao) as acao,
    cast(acertou as boolean) as acertou,
    cast(dinheiro as integer) as dinheiro,
    cast(honra as integer) as honra
from {{ ref('bronze_consultas') }}
where id_evento is not null
