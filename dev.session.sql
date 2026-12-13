SELECT company_name, job_title, COUNT(DISTINCT job_id) as job_change FROM dev.snapshots.job_postings_snapshot 
WHERE dbt_valid_to IS NOT NULL 
GROUP BY company_name, job_title
ORDER BY job_change DESC