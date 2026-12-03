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
   and (EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = i.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') OR EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597, gl_code_combinations gcc0597 WHERE aili0597.invoice_id = i.invoice_id AND gcc0597.code_combination_id = aili0597.dist_code_combination_id AND gcc0597.segment1 = '0597') OR (i.accts_pay_code_combination_id IS NULL AND NOT EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597 WHERE aili0597.invoice_id = i.invoice_id AND aili0597.dist_code_combination_id IS NOT NULL) AND i.org_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597'))) /* FILTRE SOCIETE 0597 */
 order by i.attribute9 , i.invoice_num)