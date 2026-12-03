/* Liste de controle des contrats HELIOS */
/* Formatted on 07/12/2011 15:18:51 (QP5 v5.185.11230.41888) */
WITH   REP AS (SELECT DCSI1.PO_HEADER_ID ID, 
                      SUM(DCSI1.UNITE_OEUVRE) UO 
                 FROM DKA.DKA_CONTRAT_SSTR_IMPUTATION DCSI1 
                GROUP BY DCSI1.PO_HEADER_ID) 
SELECT /*+ NO_INDEX(HLA11) */ HAOU.NAME "OU",
       SUBSTR (HAOU.NAME , 1, 3) "Etab",
       SUBSTR (HAOU.NAME , 4, 4) "Sté",
       PHA.SEGMENT1 "Num Contrat", 
       PHA.REVISION_NUM "V", 
       translate(translate(translate(translate(translate(translate(DCS.REF_CONTRAT_FOURNISSEUR, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Ref Fournisseur",
       PHA.CREATION_DATE "Date création", 
       PV.SEGMENT1 "Num Fourn", 
       PV.VENDOR_NAME "Nom Fournisseur", 
       PV.END_DATE_ACTIVE "Date fin Fourn", 
       PVSA.VENDOR_SITE_CODE "Code site", 
       PVSA.INACTIVE_DATE "Date fin Site", 
       PVSA.PURCHASING_SITE_FLAG "Site HA", 
       PVSA.FAX "Num Fax", 
       translate(translate(translate(translate(translate(translate(DCS.DESCRIPTION_SPECIFIQUE_CONTRAT, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Description contrat",
       TO_CHAR (PHA.START_DATE, 'YYYY.MM') "Début période",
       TO_CHAR (PHA.END_DATE, 'YYYY.MM') "Fin période",
       CASE WHEN (PHA.END_DATE < SYSDATE
                  AND ( DCS.NB_RECONDUCTION IS NULL
                     OR DCS.NB_RECONDUCTION <= DCS.RECONDUCTION_NUM))
            THEN 'YES'
            ELSE 'NO'
       END "Echu",
       PHA.START_DATE "Date début", 
       PHA.END_DATE "Date fin", 
       PHA1.SEGMENT1 "Cde en cours", 
       PHA1.REVISION_NUM "R", 
       PHA1.CLOSED_CODE "Statut Cde", 
       decode(PHA1.ATTRIBUTE13,'OUI','Oui','Non') "Pmt Dir Cde",
       decode(PHA1.ATTRIBUTE14,'OUI','Oui','Non') "Prest Unit.",
       DCS.NB_RECONDUCTION "Nb Rec.", 
       DCS.RECONDUCTION_NUM "Num Rec.", 
       DCS.PREAVIS_RESILIATION "Préavis résiliation", 
       DCS.PERIODICITE_FACTURATION "Nb Fact.", 
       PHA.BLANKET_TOTAL_AMOUNT "Montant période", 
       translate(translate(translate(translate(translate(translate(DCS.COMMENTAIRE_FACTURATION, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Commentaire facturation",
       DCS.NB_INTERVENTION "Nb Intervention", 
       DCS.PERIODICITE_INTERVENTION "Périodicité intervention", 
       PHA.ATTRIBUTE5 "Catégorie achat", --       decode((decode(MCB1.ATTRIBUTE1,'OUI',1,0)+decode(MCB1.ENABLED_FLAG,'Y',1,0)+decode(MCB1.DISABLE_DATE ,Null,1,0)),3,'Oui','Non')  "Cat. active",         
       DCSI.EXPENDITURE_TYPE "Type de dépense", 
       decode(PET.ATTRIBUTE3,'Y','Oui','Non')||'.'||decode(PET.ATTRIBUTE5,'Y','Oui','Non') "Projet + SSTR", 
       case when PTC.START_DATE_ACTIVE is not null and (PTC.END_DATE_ACTIVE is null or PTC.END_DATE_ACTIVE > trunc(SYSDATE))
            then 'Actif'
            else 'Inactif'
       end "Statut type de dépense",
       PAPF.FULL_NAME "Gestionnaire", 
       PAPF.EFFECTIVE_END_DATE "Date fin Empl", 
       PJ.NAME "Fonction", 
       PJ.ATTRIBUTE3 "SSTR", 
       DECODE(PA.AGENT_ID, NULL, 'Non', 'Oui') "Ach.", 
       PAPF.ATTRIBUTE2 "Etab. Gest.", 
       DCSI.CONTRAT_IMPUTATION_ID "ID Ligne", 
       HLA.LOCATION_CODE "Lieu prestation", 
       HLA.SHIP_TO_SITE_FLAG "Lieu livr.", 
       HLA.INACTIVE_DATE "Date fin lieu livr", 
       HLA1.LOCATION_CODE "Lieu facturation", 
       case when length(HLA1.LOCATION_CODE) = 6 and HLA1.LOCATION_CODE != 'DALKIA'
            then substr(HLA1.LOCATION_CODE,3,4)
            when length(HLA1.LOCATION_CODE) = 7
            then substr(HLA1.LOCATION_CODE,4,4)
            when length(HLA1.LOCATION_CODE) = 8
            then substr(HLA1.LOCATION_CODE,5,4)
            else Null       
       end "Sté Fact",
       HLA1.INACTIVE_DATE "Date fin lieu fact", 
       HAOU2.NAME "UO Projet",
       PPA.SEGMENT1 "Projet", 
       PTA.TASK_NUMBER "Tâche",
       case when ppa.attribute8 is not null
            then TO_DATE(SUBSTR(ppa.attribute8,1,10),'YYYY/MM/DD')
            else Null
       end "Date clôture projet",
       case when PTA.attribute2 is not null
            then TO_DATE(SUBSTR(PTA.attribute2,1,10),'YYYY/MM/DD')
            else Null
       end "Date clôture tâche",
       PTA.COMPLETION_DATE "Date fermeture tâche",
       HAOU.NAME "CF", 
       DCSI.UNITE_OEUVRE "Unité Oeuvre", 
       PHA.BLANKET_TOTAL_AMOUNT * DCSI.UNITE_OEUVRE / REP.UO "Montant", 
       decode(PHA.ATTRIBUTE13,'OUI','OUI','NON') "Pmt Dir Contrat",
       DCS.DATE_RESILIATION "Date résiliation",
       PHA.AUTHORIZATION_STATUS "Statut Autorisation", 
       PHA.CLOSED_CODE "Statut Fermeture", 
       PHA.CLOSED_DATE "Date fermeture",
       PHA.APPROVED_FLAG "Apprv", 
       PHA.USER_HOLD_FLAG "Bloqué User", 
       PHA.FROZEN_FLAG "Gelé", 
       PHA.CANCEL_FLAG "Annulé",
       FU1.USER_NAME "Créer par",
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION) "Nom créer",
       FU2.USER_NAME "Modifier par",
       decode (FU2.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU2.DESCRIPTION) "Nom Modification",
       PHA.LAST_UPDATE_DATE "Date modification",
       case when (     PV.END_DATE_ACTIVE is null
                  and (PVSA.INACTIVE_DATE is null and PVSA.PURCHASING_SITE_FLAG = 'Y')
                  and (PAPF.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY') and PJ.ATTRIBUTE3 = 'OUI' and DECODE(PA.AGENT_ID, NULL, 'Non', 'Oui') = 'Oui')
                  and (HLA.SHIP_TO_SITE_FLAG = 'Y' and HLA.INACTIVE_DATE is null)
                  and (PTA.COMPLETION_DATE is null or PTA.COMPLETION_DATE > trunc(sysdate))
                  and HAOU.NAME = HAOU2.NAME)
            then 'VRAI'
            else 'FAUX'
       end "Statut",
       case when PV.END_DATE_ACTIVE is null
            then null
            else 'Fourn. désactivé'
       end "Ctrl Fournisseur",
       case when (PVSA.INACTIVE_DATE is null and PVSA.PURCHASING_SITE_FLAG = 'Y')
            then null
            else 'Site désactivé'
       end "Ctrl Site",
       case when decode(PET.ATTRIBUTE3,'Y','Oui','Non')||'.'||decode(PET.ATTRIBUTE5,'Y','Oui','Non') = 'Oui.Oui'
                 and (PTC.START_DATE_ACTIVE is not null and (PTC.END_DATE_ACTIVE is null or PTC.END_DATE_ACTIVE > trunc(SYSDATE)))
            then null
            else 'Type d edépense non valide'
       end "Ctrl Type de dépense",
       case when (PAPF.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY') and PJ.ATTRIBUTE3 = 'OUI' and DECODE(PA.AGENT_ID, NULL, 'Non', 'Oui') = 'Oui')
            then null
            else 'Gestionnaire non valide'
       end "Ctrl Gestionnaire",
       case when (HLA.SHIP_TO_SITE_FLAG = 'Y' and HLA.INACTIVE_DATE is null)
            then null
            else 'Lieu non valide'
       end "Ctrl Lieu",
       case when (TO_DATE(SUBSTR(NVL(PPA.attribute7, '4712/12/31'), 9, 2) || '/' || SUBSTR(NVL(PPA.attribute7, '4712/12/31'), 6, 3) || SUBSTR(NVL(PPA.attribute7, '4712/12/31'), 1, 4), 'DD/MM/YYYY') > trunc(sysdate))
            then null
            else 'projet fermé'
       end "Ctrl Projet",
       case when HAOU.NAME <> HAOU2.NAME
            then 'OU Contrat # OU Projet'
            when   ((length(HLA1.LOCATION_CODE) = 6 and HLA1.LOCATION_CODE != 'DALKIA') and (substr(HLA1.LOCATION_CODE,3,4) = SUBSTR (HAOU.NAME , 4, 4)))
                 or (length(HLA1.LOCATION_CODE) = 7 and (substr(HLA1.LOCATION_CODE,4,4) = SUBSTR (HAOU.NAME , 4, 4)))
                 or (length(HLA1.LOCATION_CODE) = 8 and (substr(HLA1.LOCATION_CODE,5,4) = SUBSTR (HAOU.NAME , 4, 4)))
            then Null
            else 'Sté OU#Sté Fact.' 
       end "Ctrl Société" 
  FROM PO.PO_HEADERS_ALL PHA 
     inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PHA.ORG_ID     
     inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PHA.VENDOR_ID  
     inner join AP.AP_SUPPLIER_SITES_ALL PVSA on PVSA.VENDOR_SITE_ID = PHA.VENDOR_SITE_ID
     inner join DKA.DKA_CONTRAT_SSTR DCS on DCS.PO_HEADER_ID = PHA.PO_HEADER_ID
     inner join DKA.DKA_CONTRAT_SSTR_IMPUTATION DCSI on DCSI.PO_HEADER_ID = PHA.PO_HEADER_ID 
     left outer join PO.PO_HEADERS_ALL PHA1 on PHA1.PO_HEADER_ID = DCS.COMMANDE_ID 
     inner join INV.MTL_CATEGORIES_B MCB on (    MCB.SEGMENT1 = substr(PHA.ATTRIBUTE5,1,2)
                                              and MCB.SEGMENT2 = substr(PHA.ATTRIBUTE5,4,2) 
                                              and MCB.SEGMENT3 = substr(PHA.ATTRIBUTE5,7,2) 
                                              and MCB.SEGMENT4 = substr(PHA.ATTRIBUTE5,10,2) )
     inner join HR.HR_LOCATIONS_ALL HLA on HLA.LOCATION_ID = DCSI.LOCATION_ID
     inner join HR.HR_LOCATIONS_ALL HLA1 on HLA1.LOCATION_ID = PHA.BILL_TO_LOCATION_ID
     inner join PA.PA_PROJECTS_ALL PPA on PPA.PROJECT_ID = DCSI.PROJECT_ID
     inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU2 on HAOU2.ORGANIZATION_ID = PPA.ORG_ID     
     inner join PA.PA_TASKS PTA on PTA.TASK_ID = DCSI.TASK_ID
     inner join PA.PA_EXPENDITURE_TYPES PET on PET.EXPENDITURE_TYPE = DCSI.EXPENDITURE_TYPE
     left outer join PA.PA_TRANSACTION_CONTROLS PTC on (PTC.TASK_ID = DCSI.TASK_ID 
                                                     AND PTC.project_id = DCSI.PROJECT_ID
                                                     and PTC.EXPENDITURE_TYPE = DCSI.EXPENDITURE_TYPE )
     inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU1 on HAOU1.ORGANIZATION_ID = PPA.CARRYING_OUT_ORGANIZATION_ID
     inner join HR.PER_ALL_PEOPLE_F PAPF on PAPF.PERSON_ID = DCS.SIGNATAIRE_CONTRAT 
     inner join HR.PER_ALL_ASSIGNMENTS_F PAAF on PAAF.PERSON_ID = PAPF.PERSON_ID  
     inner join HR.PER_JOBS PJ on PJ.JOB_ID = PAAF.JOB_ID
     inner join REP REP on REP.ID = PHA.PO_HEADER_ID
     inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PHA.CREATED_BY
     inner join APPLSYS.FND_USER FU2 on FU2.USER_ID = PHA.LAST_UPDATED_BY
     left outer join PO.PO_AGENTS PA on PA.AGENT_ID = PAPF.PERSON_ID
 WHERE PHA.TYPE_LOOKUP_CODE = 'CONTRACT' 
   AND PHA.ATTRIBUTE4 IN ('CONTRAT SOUS-TRAITANCE', 'CONTRAT DEPENDANT')
--   and PHA.SEGMENT1 = '4059642ST'
   AND (PHA.CLOSED_CODE is null OR PHA.CLOSED_CODE = 'OPEN') 
   AND PAPF.EFFECTIVE_END_DATE = (SELECT MAX(PAP1.EFFECTIVE_END_DATE) 
                                     FROM HR.PER_ALL_PEOPLE_F PAP1 
                                    WHERE PAP1.PERSON_ID = PAPF.PERSON_ID) 
   AND PAAF.EFFECTIVE_END_DATE = (SELECT MAX(PAAF1.EFFECTIVE_END_DATE) 
                                     FROM HR.PER_ALL_ASSIGNMENTS_F PAAF1 
                                    WHERE PAAF1.PERSON_ID = PAAF.PERSON_ID) 
   AND PJ.OBJECT_VERSION_NUMBER = (SELECT MAX(PJ1.OBJECT_VERSION_NUMBER) 
                                      FROM HR.PER_JOBS PJ1 
                                      WHERE PJ1.JOB_ID = PJ.JOB_ID) 
   AND EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597' AND (pda0597.po_header_id IN (SELECT dcsa0597.commande_id FROM DKA.DKA_CONTRAT_SSTR_ARCHI dcsa0597 WHERE dcsa0597.po_header_id = PHA.PO_HEADER_ID) OR pda0597.po_line_id IN (SELECT pla0597.po_line_id FROM po_lines_all pla0597 WHERE pla0597.contract_id = PHA.PO_HEADER_ID))) /* FILTRE SOCIETE 0597 */
;