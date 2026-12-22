{{ config(materialized='table') }}

SELECT neighbourhood_group AS borough,
       neighbourhood AS quartier,
       COUNT(*) AS nb_annonces,
       ROUND(AVG(price),2) AS prix_moyen
FROM {{ref('stg_listings')}}
GROUP BY neighbourhood_group,neighbourhood
HAVING COUNT(*) > 30
