{{config(materialized='table')}}

SELECT neighbourhood_group AS borough,
       COUNT(*) AS nb_annonces,
       ROUND(AVG(price),2) AS prix_moyen,
       COUNT(DISTINCT neighbourhood) AS nb_quartiers
FROM {{ref('stg_listings')}}
GROUP BY neighbourhood_group