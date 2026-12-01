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
union 
select dih.po_number commande, UO, po_creation_date date_commande, site_supplier_name || ' - ' || asp.vendor_name fournisseur, message_text motif
from dka_ipocde_headers dih, dka_ipocde_lines dil, dka_program_messages dpm, ap_suppliers asp
where to_char(dil.record_id) = to_char(dpm.table_id)
and dih.po_number = dil.po_number
and dpm.table_name ='DKA_IPOCDE_LINES'
and dih.supplier_number = asp.segment1 (+))