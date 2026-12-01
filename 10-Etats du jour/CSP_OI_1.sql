    SELECT a.doc_category_code AS DOC_CATEGORY_CODE,
    
       to_char(a.creation_date, 'DD/MM/YYYY HH24:MI:SS') AS CREATION_DATE,
    
       a.source AS SOURCE,
    
       a.attribute9 AS ATTRIBUTE9,
    
       a.invoice_id AS INVOICE_ID,
    
       a.vendor_num AS VENDOR_NUM,
    
       a.vendor_name AS VENDOR_NAME,
    
       a.vendor_site_code AS VENDOR_SITE_CODE,
    
       a.operating_unit AS OPERATING_UNIT,
    
       a.invoice_type_lookup_code AS INVOICE_TYPE_LOOKUP_CODE,
    
       a.invoice_num AS INVOICE_NUM,
    
       to_char(a.invoice_date, 'DD/MM/YYYY') AS INVOICE_DATE,
    
       to_char(a.gl_date, 'DD/MM/YYYY') AS GL_DATE,
    
       a.invoice_amount AS INVOICE_AMOUNT,
    
       a.description AS DESCRIPTION,
    
       a.pay_group_lookup_code AS PAY_GROUP_LOOKUP_CODE,
    
       a.group_id AS GROUP_ID,
    
       CASE
         WHEN EXISTS (SELECT 'X'
                 FROM fnd_attached_documents fad
                WHERE fad.pk1_value = TO_CHAR(A.INVOICE_ID)
                  AND fad.entity_name = 'AP_INVOICES_INTERFACE') THEN
          'OUI'
         ELSE
          'NON'
       END AS EXIST_IMAGE_FACTURE
FROM ap_invoices_interface a
 WHERE a.status = 'REJECTED'
   and a.source != 'AMONTS'
