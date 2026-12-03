    select dii.RECEIPT_NUM AS RECEIPT_NUM,
    
       dii.ORG AS ORG,
    
       dii.VENDOR_NUM AS VENDOR_NUM,
    
       dii.VENDOR_SITE_CODE AS VENDOR_SITE_CODE,
    
       dii.ID_SITE_IVALUA AS ID_SITE_IVALUA,
    
       dii.RECEIPT_DATE AS RECEIPT_DATE,
    
       dii.BORDEREAU_NUM AS BORDEREAU_NUM,
    
       dii.COMMENTAIRE AS COMMENTAIRE,
    
       dii.TRANSACTION_TYPE AS TRANSACTION_TYPE,
    
       dii.DOCUMENT_NUM AS DOCUMENT_NUM,
    
       dii.ID_LIGNE_IVALUA AS ID_LIGNE_IVALUA,
    
       dii.QUANTITY AS QUANTITY,
    
       dii.FLAG_REC_FINALE AS FLAG_REC_FINALE,
    
       dii.ID_MVT_REC AS ID_MVT_REC,
    
       dii.ID_MVT_ORIGINE AS ID_MVT_ORIGINE,
    
       dii.CREATION_DATE AS CREATION_DATE,
    
       dii.CREATED_BY AS CREATED_BY,
    
       dii.LAST_UPDATE_DATE AS LAST_UPDATE_DATE,
    
       dii.LAST_UPDATED_BY AS LAST_UPDATED_BY,
    
       dii.STATUT AS STATUT,
    
       dii.FILE_NAME AS FILE_NAME,
    
       dii.LINE_NUM AS LINE_NUM,
    
       dii.RECORD_ID AS RECORD_ID,
    
       dii.REQUEST_ID AS REQUEST_ID,
    
       dii.LOADER_REQUEST_ID AS LOADER_REQUEST_ID,
    
       dii.INTERFACE_TRANSACTION_ID AS INTERFACE_TRANSACTION_ID,
    
       dii.SHIPMENT_LINE_ID AS SHIPMENT_LINE_ID,
    
       dii.TRANSACTION_ID AS TRANSACTION_ID,
    
       dii.PARENT_TRANSACTION_ID AS PARENT_TRANSACTION_ID,
    
       dii.VENDOR_ID AS VENDOR_ID,
    
       dii.ORG_ID AS ORG_ID,
    
       dii.VENDOR_SITE_ID AS VENDOR_SITE_ID,
    
       dii.RECEIPT_DATE_NEW AS RECEIPT_DATE_NEW,
    
       dii.CMD_ID AS CMD_ID,
    
       dii.LIGNE_ID AS LIGNE_ID,
    
       dii.UNIT_OF_MEASURE AS UNIT_OF_MEASURE,
    
       dii.LINE_LOCATION_ID AS LINE_LOCATION_ID,
    
       dii.PO_DISTRIBUTION_ID AS PO_DISTRIBUTION_ID,
    
       dii.SHIPMENT_HEADER_ID AS SHIPMENT_HEADER_ID,
    
       SUBSTR(dka.message_text, 1,50) 
 AS MESSAGE_TEXT
from DKA.dka_iporec_interface dii, dka_program_messages dka
 where dii.statut = 'REJECTED'
   and to_char(dii.record_id) = to_char(dka.table_id)
   and (EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pda0597.po_distribution_id = dii.po_distribution_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597') OR (dii.po_distribution_id IS NULL AND EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pda0597.line_location_id = dii.line_location_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597')) OR (dii.po_distribution_id IS NULL AND dii.line_location_id IS NULL AND EXISTS (SELECT 1 FROM po_headers_all pha0597, po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pha0597.segment1 = dii.document_num AND pha0597.org_id = dii.org_id AND pda0597.po_header_id = pha0597.po_header_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597')) OR (dii.po_distribution_id IS NULL AND dii.line_location_id IS NULL AND NOT EXISTS (SELECT 1 FROM po_headers_all pha0597 WHERE pha0597.segment1 = dii.document_num AND pha0597.org_id = dii.org_id) AND dii.org_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597'))) /* FILTRE SOCIETE 0597 */