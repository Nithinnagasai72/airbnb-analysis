{{ config(materialized='table') }}

select
    * exclude (neighbourhood_group, neighbourhood),
    case
        when neighbourhood_group = 'Manhatan' then 'Manhattan'
        when neighbourhood_group = 'Brookln' then 'Brooklyn'
        else neighbourhood_group
    end as neighbourhood_group,
    replace(neighbourhood,'''S','''s') as neighbourhood
from {{source('raw','listings')}}
where neighbourhood_group <> 'Unknown'
  and price is not null