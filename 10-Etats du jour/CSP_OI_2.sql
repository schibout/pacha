    select attribute9 AS ATTRIBUTE9,
    NAME AS NAME,
    doc_category_code AS DOC_CATEGORY_CODE,
    description AS DESCRIPTION,
    invoice_num AS INVOICE_NUM,
    invoice_id AS INVOICE_ID,
    attribute10 AS ATTRIBUTE10
FROM (
SELECT distinct  i.attribute9,  o.NAME, doc_category_code, r.description, i.invoice_num,  i.invoice_id,i.attribute10
  from AP_INVOICES_INTERFACE     i,
       AP_INTERFACE_REJECTIONS_V r,
       hr_operating_units        o
 where i.status = 'REJECTED'
   and i.invoice_id = r.invoice_id(+)
   and i.org_id = o.organization_id
   and i.source != 'AMONTS'
 order by i.attribute9 , i.invoice_num)