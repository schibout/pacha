    SELECT DISTINCT name AS UO,
    
    segment1 AS NUMERO_COMMANDE,
    
    line_num AS NUMERO_LIGNE_CDE,
    
    transaction_type AS TYPE_MOUVEMENT,
    
    transact_qty AS TRANSACT_QTY,
    
    creation_date AS DATE_CREATION_REC_ORACLE,
    
    transaction_date 
 AS DATE_MOUVEMENT_DS
FROM 
   ( select distinct houa.name , pha.segment1, pla.line_num  , a.transaction_type , a.transact_qty,   a.creation_date , a.transaction_date 
from RCV_VRC_TXS_V a ,
po_headers_all pha , po_lines_all pla, hr_all_organization_units houa
where houa.organization_id = pha.org_id
and pha.po_header_id = a.po_header_id
and a.po_line_id = pla.po_line_id
and pla.po_header_id = pha.po_header_id
and a.transaction_type in ('RECEIVE' ,'CORRECT')
and EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pda0597.po_line_id = pla.po_line_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
and EXISTS (select 'X' from
ap_invoice_lines_all aila ,AP_PAYMENT_SCHEDULES_ALL APPSA
where aila.po_header_id = pha.po_header_id
and aila.po_line_id = a.po_line_id
and  Aila.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = appsa.invoice_id
and aha.hold_lookup_code like 'En litige%'
and aha.release_reason is null))
order by 2,3)