    select FOURNISSEUR AS FOURNISSEUR,
    SITE AS SITE,
    UO AS UO,
    MOTIF AS MOTIF
from (
select num_fournisseur fournisseur, null site, null UO ,dpm.message_text motif  from APPS.dka_ipofrs_entetes didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_ENTETES'
UNION
select num_fournisseur fournisseur, didi.nom_adresse_site , null UO ,dpm.message_text motif  from APPS.dka_ipofrs_lignes didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_LIGNES'
UNION

select num_fournisseur fournisseur, didi.nom_adresse_site , perimetre_homologation UO ,dpm.message_text motif  from APPS.dka_ipofrs_homologations didi,  dka_program_messages dpm
where to_char(didi.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOFRS_HOMOLOGATIONS')