{% set roles = ['data scientist', 'data engineer', 'data analyst'] -%}

{% for role in roles -%}
    SELECT  search_term, COUNT(*) AS search_count
    FROM {{ ref('stg_job_postings') }}
    WHERE search_term = '{{ role | title }}'
    GROUP BY search_term
    {{ 'UNION ALL' if not loop.last }}
{%- endfor %}