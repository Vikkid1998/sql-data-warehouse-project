
/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze-> Silver)
===============================================================================
Script Purpose:
    This stored procedure performs the ETL (Extract,Transform,Load) process to Populate 
	the 'silver' schema tables from the 'bronze' schema.
    - Truncates silver tables before loading data.
    
Parameters:
    None.
    This stored procedure does not accept any parameters or return any values.

Usage Example:
    EXEC silver.load_silver;

===============================================================================
*/
CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
    DECLARE @start_time DATETIME,
            @end_time DATETIME,
            @batch_start_time DATETIME,
            @batch_end_time DATETIME;
BEGIN TRY
	SET @batch_start_time =GETDATE()
	    PRINT '================================================';
        PRINT 'Loading Silver Layer';
        PRINT '================================================';

        PRINT '------------------------------------------------';
        PRINT 'Loading CRM Tables';
        PRINT '------------------------------------------------';
	

	SET @start_time = GETDATE();
	PRINT'>>TRUNCATING TABLE:silver.crm_cust_info';
	TRUNCATE TABLE silver.crm_cust_info;
	PRINT'>>INSERTING TABLE:silver.crm_cust_info';
	INSERT INTO silver.crm_cust_info (
		cst_id,
		cst_key,
		cst_firstname,
		cst_lastname,
		cst_marital_status,
		cst_gndr,
		cst_create_date)
	SELECT 
	cst_id,
	cst_key,
	TRIM(cst_firstname) as cst_firstname,
	TRIM(cst_lastname) AS cst_lastname,
	CASE WHEN UPPER(TRIM(cst_marital_status))='S' THEN 'SINGLE'
		 WHEN UPPER(TRIM(cst_marital_status))='M' THEN 'MARRIED'
		 ELSE 'n/a'
		 END cst_marital_status,
	CASE WHEN UPPER(TRIM(cst_gndr))='F' THEN 'FEMALE'
		 WHEN UPPER(TRIM(cst_gndr))='M' THEN 'MALE'
		 ELSE 'n/a'
		 END cst_gndr,
	cst_create_date 
	FROM 
	(
	select *,
	ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
	from bronze.crm_cust_info
	WHERE cst_id is NOT NULL
	)t WHERE flag_last=1 
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')



	--Loading silver.crm_prd_info
	SET @start_time =GETDATE();
	PRINT'>>TRUNCATING TABLE:silver.crm_prd_info';
	TRUNCATE TABLE silver.crm_prd_info;
	PRINT'>>INSERTING TABLE:silver.crm_prd_info';
	INSERT INTO silver.crm_prd_info(
		prd_id		,
		cat_id		,
		prd_key		,
		prd_nm		,
		prd_cost	,
		prd_line	, 
		prd_start_dt ,
		prd_end_dt 
		)
	SELECT 
	prd_id,
	REPLACE(SUBSTRING(prd_key,1,5),'-','_') AS cat_id,
	SUBSTRING(prd_key,7,LEN(prd_key)) AS prd_key,
	prd_nm,
	ISNULL (prd_cost,0) AS prd_cost,
	CASE UPPER(TRIM(prd_line))
		 WHEN 'M' THEN 'Mountain'
		 WHEN 'R' THEN 'Road'
		 WHEN 'S' THEN 'Other Sales'
		 WHEN 'T' THEN 'Touring'
		 ELSE 'n/a'
	END as prd_line,
	CAST(prd_start_dt AS DATE) AS prd_start_dt,
	CAST(LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt)-1 AS DATE) AS prd_end_dt 
	FROM bronze.crm_prd_info
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')




	SET @start_time =GETDATE()
	PRINT'>>TRUNCATING TABLE:silver.crm_sales_details';
	TRUNCATE TABLE silver.crm_sales_details
	PRINT'>>INSERTING TABLE:silver.crm_sales_details';
	INSERT INTO silver.crm_sales_details(
	sls_ord_num ,
	sls_prd_key ,
	sls_cust_id ,
	sls_order_dt ,
	sls_ship_dt ,
	sls_due_dt ,
	sls_sales ,
	sls_quantity ,
	sls_price 
	)
	SELECT
	sls_ord_num,
	sls_prd_key,
	sls_cust_id,
	CASE WHEN sls_order_dt<=0 OR LEN(sls_order_dt)!=8 THEN NULL
		ELSE CAST(CAST(sls_order_dt AS VARCHAR) AS DATE)
		END sls_order_dt,
	CASE WHEN sls_ship_dt<=0 OR LEN(sls_ship_dt)!=8 THEN NULL
		ELSE CAST(CAST(sls_ship_dt AS VARCHAR) AS DATE)
		END sls_ship_dt,
	CASE WHEN sls_due_dt<=0 OR LEN(sls_due_dt)!=8 THEN NULL
		ELSE CAST(CAST(sls_due_dt AS VARCHAR) AS DATE)
		END sls_due_dt,
	CASE WHEN sls_sales IS NULL OR sls_sales<=0 OR sls_sales!=sls_quantity*ABS(sls_price)
	THEN sls_quantity*ABS(sls_price)
	ELSE sls_sales
	END AS sls_sles,
	sls_quantity,
	case when sls_price is null or sls_price<=0
			then sls_sales/nullif(sls_quantity,0)
		else sls_price
	end as sls_price
	FROM bronze.crm_sales_details
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')


	SET @start_time = GETDATE()
	PRINT'>>TRUNCATING TABLE:silver.erp_loc_a101';
	TRUNCATE TABLE silver.erp_loc_a101
	PRINT'>>INSERTING TABLE:silver.erp_loc_a101';
	INSERT INTO silver.erp_loc_a101 (cid,cntry)
	select REPLACE(cid,'-','')cid,
	CASE WHEN TRIM(cntry)='DE' THEN 'Germany'
		WHEN TRIM(cntry) IN('US','USA') THEN 'United States'
		WHEN TRIM(cntry)='' OR cntry IS NULL THEN 'N/A'
		ELSE cntry
	end cntry
	from bronze.erp_loc_a101 
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')








	SET @start_time = GETDATE()
	PRINT'>>TRUNCATING TABLE:silver.erp_cust_az12';
	TRUNCATE TABLE silver.erp_cust_az12
	PRINT'>>INSERTING TABLE:silver.erp_cust_az12';
	INSERT INTO silver.erp_cust_az12 (cid,bdate,gen)

	SELECT CASE WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid,4,LEN(cid)) ELSE cid END cid,
	CASE WHEN bdate>getdate() then null else bdate end as bdate,
	CASE WHEN UPPER(TRIM(gen)) IN ('F','FEMALE') THEN 'FEMALE'
		WHEN UPPER(TRIM(gen)) IN ('M','MALE') THEN 'MALE'
		ELSE 'N/A'
	END AS gen from bronze.erp_cust_az12
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')





	SET @start_time = GETDATE()
	PRINT'>>TRUNCATING TABLE:silver.erp_px_cat_g1v2';
	TRUNCATE TABLE silver.erp_px_cat_g1v2
	PRINT'>>INSERTING TABLE:silver.erp_px_cat_g1v2';
	INSERT INTO silver.erp_px_cat_g1v2
	(id,cat,subcat,maintenance)
	SELECT
	id,
	cat,
	subcat,
	maintenance 
	FROM bronze.erp_px_cat_g1v2
	SET @end_time = GETDATE();
	PRINT('Load Duration>>' + CAST(DATEDIFF(SECOND,@start_time,@end_time)AS NVARCHAR) +'seconds')


	SET @batch_end_time = GETDATE()
	PRINT'==================================================================================='
	PRINT 'LOADING SILVER LAYER IS COMPLETED'
	PRINT('Total Duration:' + CAST(DATEDIFF(SECOND,@batch_start_time,@batch_end_time)AS NVARCHAR) +'seconds')
	PRINT'==========================================================================='

END TRY 
BEGIN CATCH
	PRINT'==========================================================='
	PRINT 'ERROR OCCURED DURING LOADING BRONZE LAYER'
	PRINT 'ERROR MESSAGE' +ERROR_MESSAGE();
	PRINT 'ERROR MESSAGE' +CAST(ERROR_MESSAGE() AS NVARCHAR);
	PRINT 'ERROR MESSAGE' +CAST(ERROR_STATE() AS NVARCHAR);
END CATCH
END
