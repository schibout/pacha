    select distinct name AS UO,
    
      segment1 AS NUMERO_COMMANDE,
    
      invoice_num AS NUMERO_AVOIR,
    
      creation_date AS DATE_CREATION_AVOIR,
    
      invoice_id  
 AS ID_AVOIR
From (select distinct houa.name , pha.segment1 ,ai.invoice_num , ai.creation_date ,ai.invoice_id 
from po_headers_all pha , hr_all_organization_units houa, ap_invoices_all ai, ap_invoice_lines_all ail
where ai.invoice_id = ail.invoice_id
and ai.invoice_type_lookup_code ='CREDIT'
and houa.organization_id = pha.org_id
and pha.po_header_id = ail.po_header_id
and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = ai.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
and EXISTS (select 'X' from ap_invoices_all aia,
ap_invoice_lines_all aila ,AP_PAYMENT_SCHEDULES_ALL APPSA
where aia.invoice_id = aila.invoice_id
and aila.po_header_id = pha.po_header_id

and  Aia.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0
and aia.invoice_type_lookup_code ='STANDARD'
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = APPSA.invoice_id
and aha.hold_lookup_code like 'En litige%'
and aha.release_reason is null))
order by 2,3)