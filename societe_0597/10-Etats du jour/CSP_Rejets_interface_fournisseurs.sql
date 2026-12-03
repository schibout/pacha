    select FOURNISSEUR AS FOURNISSEUR,
    SITE AS SITE,
    UO AS UO,
    MOTIF AS MOTIF
from (
select num_fournisseur fournisseur, null site, null UO ,dpm.message_text motif  from APPS.dka_ipofrs_entetes didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_ENTETES'
and EXISTS (SELECT 1 FROM ap_suppliers asp0597, ap_supplier_sites_all apss0597, gl_code_combinations gcc0597 WHERE asp0597.segment1 = didi.num_fournisseur AND apss0597.vendor_id = asp0597.vendor_id AND gcc0597.code_combination_id = apss0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
UNION
select num_fournisseur fournisseur, didi.nom_adresse_site , null UO ,dpm.message_text motif  from APPS.dka_ipofrs_lignes didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_LIGNES'
and EXISTS (SELECT 1 FROM ap_suppliers asp0597, ap_supplier_sites_all apss0597, gl_code_combinations gcc0597 WHERE asp0597.segment1 = didi.num_fournisseur AND apss0597.vendor_id = asp0597.vendor_id AND gcc0597.code_combination_id = apss0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
UNION

select num_fournisseur fournisseur, didi.nom_adresse_site , perimetre_homologation UO ,dpm.message_text motif  from APPS.dka_ipofrs_homologations didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_HOMOLOGATIONS' and EXISTS (SELECT 1 FROM ap_suppliers asp0597, ap_supplier_sites_all apss0597, gl_code_combinations gcc0597 WHERE asp0597.segment1 = didi.num_fournisseur AND apss0597.vendor_id = asp0597.vendor_id AND gcc0597.code_combination_id = apss0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */)