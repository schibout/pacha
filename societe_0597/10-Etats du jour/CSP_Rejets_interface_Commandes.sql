    select distinct COMMANDE AS COMMANDE,
    UO AS UO,
    DATE_COMMANDE AS DATE_COMMANDE,
    FOURNISSEUR AS FOURNISSEUR,
    MOTIF AS MOTIF
from (
select po_number commande, UO, po_creation_date date_commande, site_supplier_name || ' - ' || asp.vendor_name fournisseur, message_text motif
from dka_ipocde_headers dih, dka_program_messages dpm, ap_suppliers asp
where to_char(dih.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOCDE_HEADERS'
and dih.supplier_number = asp.segment1 (+)
and (EXISTS (SELECT 1 FROM po_headers_all pha0597, po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pha0597.segment1 = dih.po_number AND pda0597.po_header_id = pha0597.po_header_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597') OR (NOT EXISTS (SELECT 1 FROM po_headers_all pha0597 WHERE pha0597.segment1 = dih.po_number) AND UO IN (SELECT hou0597.name FROM hr_operating_units hou0597 WHERE hou0597.organization_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597')))) /* FILTRE SOCIETE 0597 */
union 
select dih.po_number commande, UO, po_creation_date date_commande, site_supplier_name || ' - ' || asp.vendor_name fournisseur, message_text motif
from dka_ipocde_headers dih, dka_ipocde_lines dil, dka_program_messages dpm, ap_suppliers asp
where to_char(dil.record_id) = to_char(dpm.table_id)
and dih.po_number = dil.po_number
and dpm.table_name ='DKA_IPOCDE_LINES'
and dih.supplier_number = asp.segment1 (+) and (EXISTS (SELECT 1 FROM po_headers_all pha0597, po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pha0597.segment1 = dih.po_number AND pda0597.po_header_id = pha0597.po_header_id AND gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597') OR (NOT EXISTS (SELECT 1 FROM po_headers_all pha0597 WHERE pha0597.segment1 = dih.po_number) AND UO IN (SELECT hou0597.name FROM hr_operating_units hou0597 WHERE hou0597.organization_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597')))) /* FILTRE SOCIETE 0597 */)