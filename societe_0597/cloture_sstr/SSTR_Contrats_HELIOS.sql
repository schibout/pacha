/* Helios Liste des contrats HELIOS */
/* Formatted on 07/12/2011 17:20:41 (QP5 v5.185.11230.41888) */
WITH 
APPROB as (select PAH.OBJECT_ID, 
                  PAH.EMPLOYEE_ID, 
                  PAH.ACTION_DATE
           from PO.PO_ACTION_HISTORY PAH
           where PAH.OBJECT_TYPE_CODE = 'PA' 
             and PAH.OBJECT_SUB_TYPE_CODE = 'CONTRACT'
             and PAH.SEQUENCE_NUM = (select max(PAH1.SEQUENCE_NUM)
                                      from PO.PO_ACTION_HISTORY PAH1
                                     where PAH1.OBJECT_ID = PAH.OBJECT_ID )) 
SELECT HAOU.NAME "OU",
       SUBSTR (HAOU.NAME , 1, 3) "Etab",
       SUBSTR (HAOU.NAME , 4, 4) "Sté",
       PHA.SEGMENT1 "Num Contrat",
       PHA.REVISION_NUM "V",
       translate(translate(translate(translate(translate(translate(DCS.REF_CONTRAT_FOURNISSEUR, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Ref Fournisseur",
       PHA.CREATION_DATE "Date création",
       PV.SEGMENT1 "Num Fourn",
       PV.VENDOR_NAME "Nom Fournisseur",
       PVSA.VENDOR_SITE_CODE "Code site",
       translate(translate(translate(translate(translate(translate(DCS.DESCRIPTION_SPECIFIQUE_CONTRAT, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Description contrat",
       TO_CHAR (PHA.START_DATE, 'YYYY.MM') "Début période",
       TO_CHAR (PHA.END_DATE, 'YYYY.MM') "Fin période",
       PHA.START_DATE "Date début",
       PHA.END_DATE "Date fin",
       PHA1.SEGMENT1 "Cde en cours",
       PHA1.REVISION_NUM "R",
       case when PHA1.SEGMENT1 is null
            then null
            else nvl(PHA1.CLOSED_CODE,'OPEN')
       end "Statut Cde",
       decode(PHA1.ATTRIBUTE13,'OUI','Oui','Non') "Pmt Dir Cde",
       CASE
          WHEN (    PHA.END_DATE < SYSDATE
                AND (   DCS.NB_RECONDUCTION IS NULL
                     OR DCS.NB_RECONDUCTION <= DCS.RECONDUCTION_NUM))
          THEN
             'YES'
           ELSE
             'NO'
       END "Echu",
       DCS.NB_RECONDUCTION "Nb Rec.",
       DCS.RECONDUCTION_NUM "Num Rec.",
       DCS.PREAVIS_RESILIATION "Préavis résiliation",
       DCS.PERIODICITE_FACTURATION "Nb Facture",
       PHA.BLANKET_TOTAL_AMOUNT "Montant période",
       decode(PHA.ATTRIBUTE13,'OUI','Oui','Non') "Pmt Dir Contrat",
       decode(PHA.ATTRIBUTE14,'OUI','Oui','Non') "Prest Unit.",
       translate(translate(translate(translate(translate(translate(DCS.COMMENTAIRE_FACTURATION, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' '), chr(124), ' '), chr(6), ' ') "Commentaire facturation",
       DCS.NB_INTERVENTION "Nb Intervention",
       DCS.PERIODICITE_INTERVENTION "Périodicité intervention",
       PHA.ATTRIBUTE5 "Catégorie achat",
       PAPF.FULL_NAME "Gestionnaire",
       HLA2.LOCATION_CODE "Lieu livraison",
       HLA1.LOCATION_CODE "Lieu facturation",
       HAOU2.NAME "Centre Finance",
       DCS.DATE_RESILIATION "Date résiliation",
       PHA.AUTHORIZATION_STATUS "Statut Autorisation",
       nvl(PHA.CLOSED_CODE,'OPEN') "Statut Fermeture",
       PHA.CLOSED_DATE "Date fermeture",
       PHA.APPROVED_FLAG "Apprv",
       APPROB.ACTION_DATE "Date apprv.",
       PHA.USER_HOLD_FLAG "Bloqué User",
       PHA.FROZEN_FLAG "Gelé",
       PHA.CANCEL_FLAG "Annulé"
FROM PO.PO_HEADERS_ALL PHA
  inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PHA.ORG_ID     
  INNER JOIN AP.AP_SUPPLIERS PV ON PV.VENDOR_ID = PHA.VENDOR_ID
  INNER JOIN AP.AP_SUPPLIER_SITES_ALL PVSA ON PVSA.VENDOR_SITE_ID = PHA.VENDOR_SITE_ID
  INNER JOIN DKA.DKA_CONTRAT_SSTR DCS ON DCS.PO_HEADER_ID = PHA.PO_HEADER_ID
  LEFT OUTER JOIN PO.PO_HEADERS_ALL PHA1 ON PHA1.PO_HEADER_ID = DCS.COMMANDE_ID
  INNER JOIN HR.HR_LOCATIONS_ALL HLA1 ON HLA1.LOCATION_ID = PHA.BILL_TO_LOCATION_ID
  INNER JOIN HR.HR_LOCATIONS_ALL HLA2 ON HLA2.LOCATION_ID = PHA.SHIP_TO_LOCATION_ID
  INNER JOIN HR.PER_ALL_PEOPLE_F PAPF ON (    PAPF.PERSON_ID = DCS.SIGNATAIRE_CONTRAT
                                          AND PAPF.EFFECTIVE_END_DATE =
                                                   (SELECT MAX (PAP1.EFFECTIVE_END_DATE)
                                                      FROM HR.PER_ALL_PEOPLE_F PAP1
                                                     WHERE PAP1.PERSON_ID = PAPF.PERSON_ID))
  INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF ON (    PAAF.PERSON_ID = PAPF.PERSON_ID
                                               AND PAAF.EFFECTIVE_END_DATE =
                                                      (SELECT MAX (PAAF1.EFFECTIVE_END_DATE)
                                                         FROM HR.PER_ALL_ASSIGNMENTS_F PAAF1
                                                        WHERE PAAF1.PERSON_ID = PAAF.PERSON_ID))
  INNER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU2 ON HAOU2.ORGANIZATION_ID = PAAF.ORGANIZATION_ID
  LEFT OUTER JOIN APPROB on APPROB.OBJECT_ID = PHA.PO_HEADER_ID
WHERE PHA.TYPE_LOOKUP_CODE = 'CONTRACT'
  AND PHA.ATTRIBUTE4 IN ('CONTRAT SOUS-TRAITANCE', 'CONTRAT DEPENDANT')
  AND EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = pda0597.code_combination_id AND gcc0597.segment1 = '0597' AND (pda0597.po_header_id IN (SELECT dcsa0597.commande_id FROM DKA.DKA_CONTRAT_SSTR_ARCHI dcsa0597 WHERE dcsa0597.po_header_id = PHA.PO_HEADER_ID) OR pda0597.po_line_id IN (SELECT pla0597.po_line_id FROM po_lines_all pla0597 WHERE pla0597.contract_id = PHA.PO_HEADER_ID))) /* FILTRE SOCIETE 0597 */
ORDER BY 2, 3
;
