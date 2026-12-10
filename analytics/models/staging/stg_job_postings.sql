-- grain: one row per posting per SCRAPE DAY, not per job. re-scrapes stay in;
-- the snapshot replays them, and fct_job_postings owns the dedupe to one row per job.

{% set extension_keywords = [
    'Health insurance',
    'Dental insurance',
    'Paid time off',
    'No degree mentioned'
] %}

WITH source AS (

    SELECT *
    FROM {{ source('jobs', 'raw_job_postings') }}
    WHERE error IS NOT TRUE
      AND job_id IS NOT NULL

),

-- parse the extensions JSON once; the loop below probes the parsed array
parsed AS (
    SELECT
        *,
        FROM_JSON(job_extensions_raw, 'array<string>') AS job_extensions
    FROM source
),

cleaned AS (
    SELECT
        -- ids + scrape metadata
        job_id,
        search_term,
        search_date,
        search_time AS searched_at,
        search_location,

        -- posting attributes
        job_title,
        TRIM(company_name) AS company_name,
        job_location,
        REGEXP_REPLACE(job_via, '^via ', '') AS source_platform,  -- 'via LinkedIn' scraper artifact, ~6.3k rows
        job_schedule_type,
        job_work_from_home,
        job_posted_at,
        -- salary text to numbers; raw text kept, the snapshot lesson diffs it across scrapes
        job_salary,
        {{ parse_salary('min') }} AS salary_min,
        {{ parse_salary('max') }} AS salary_max,
        ({{ parse_salary('min') }} + {{ parse_salary('max') }}) / 2 AS salary_avg,
        NULLIF(REGEXP_EXTRACT(job_salary, 'an? (year|hour|month|day|week)$', 1), '') AS salary_period,
        CASE
            WHEN job_salary IS NOT NULL
            THEN COALESCE(NULLIF(TRIM(REGEXP_EXTRACT(job_salary, '^([^0-9]+)', 1)), ''), 'USD')
        END AS salary_currency,
        {% for keyword in extension_keywords %}
        ARRAY_CONTAINS(
            job_extensions,
            '{{ keyword }}'
        ) AS has_{{ slugify(keyword) }}
        {{- "," if not loop.last }}
        {% endfor %}

    FROM parsed

)

SELECT * FROM cleaned