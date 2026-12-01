/* Formatted on 01/12/2011 13:12:19 (QP5 v5.185.11230.41888) */
with
dbl as (select PV1.NUM_1099, count(1) nbre
        FROM AP.AP_SUPPLIERS PV1
        where PV1.NUM_1099 not in ('HONORAIRE','PROVISOIRE')
        and PV1.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
        having count(1) >1
        group by PV1.NUM_1099),
SOLDE
     AS (  SELECT AIA.VENDOR_ID,
                  SUM (APSA.AMOUNT_REMAINING) SOLDE
             FROM AP.AP_INVOICES_ALL AIA
                  INNER JOIN
                     AP.AP_PAYMENT_SCHEDULES_ALL APSA
                  ON APSA.INVOICE_ID = AIA.INVOICE_ID
         GROUP BY AIA.VENDOR_ID
           HAVING SUM (APSA.AMOUNT_REMAINING) <> 0
         ORDER BY 1)
/* 01 Incohérence entre type fourn et classe de règlement */
SELECT /*+ FIRST_ROWS */ '01_TYPE_ET_CLASSE_RGLT_INCOHERENTS' "Code",
       PV.SEGMENT1 "Num Four",
       PV.VENDOR_NAME "Nom fournisseur",
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.PAY_GROUP_LOOKUP_CODE "Valeur",
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS) "Statut Partie",
       PV.END_DATE_ACTIVE "Date fin",
       FU.USER_NAME "Créer par",
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION) "Nom Création",
       PV.CREATION_DATE "Créer le",
       FU1.USER_NAME "Modif par",
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION) "Nom Modif",
       PV.LAST_UPDATE_DATE "Date modif"
  FROM AP.AP_SUPPLIERS PV
        inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PV.CREATED_BY  
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE (PV.END_DATE_ACTIVE > SYSDATE
         OR PV.END_DATE_ACTIVE IS NULL)
   AND     ((PV.VENDOR_TYPE_LOOKUP_CODE = 'EMPLOYEE'
        AND  PV.PAY_GROUP_LOOKUP_CODE NOT LIKE 'EMPLOYE')
         OR (PV.VENDOR_TYPE_LOOKUP_CODE = 'PARTENAIRE'
        AND  PV.PAY_GROUP_LOOKUP_CODE NOT LIKE 'GROUPEDKA')
         OR (PV.VENDOR_TYPE_LOOKUP_CODE = 'EXTERNAL  PARTNER'
        AND  PV.PAY_GROUP_LOOKUP_CODE NOT LIKE 'GROUPEHORSDKA')
         OR (PV.VENDOR_TYPE_LOOKUP_CODE in ('VENDOR','FACTOR')
        AND  PV.MINORITY_GROUP_LOOKUP_CODE not like 'APPRENTIS'
        AND  PV.PAY_GROUP_LOOKUP_CODE NOT LIKE 'TIERS')
         OR (PV.VENDOR_TYPE_LOOKUP_CODE in ('VENDOR','FACTOR')
        AND  PV.MINORITY_GROUP_LOOKUP_CODE like 'APPRENTIS'
        AND  PV.PAY_GROUP_LOOKUP_CODE NOT LIKE 'EMPLOYE') )
   AND EXISTS (SELECT NULL
                 FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
                WHERE PV.VENDOR_ID = PVSA.VENDOR_ID)
UNION ALL
/* 02 Incohérence entre code partenaire */
SELECT /*+ FIRST_ROWS */ '02_CODE_PARTENAIRE_INCOHERENTS',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.ATTRIBUTE2,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
        inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PV.CREATED_BY  
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE (PV.END_DATE_ACTIVE > SYSDATE
         OR PV.END_DATE_ACTIVE IS NULL)
   AND (PV.VENDOR_TYPE_LOOKUP_CODE in ('PARTENAIRE','EXTERNAL  PARTNER')
        AND (PV.ATTRIBUTE_CATEGORY <> 'PARTENAIRE'
             OR PV.ATTRIBUTE2 IS NULL
             OR PV.ATTRIBUTE2 in ('0','0000'))
         OR PV.VENDOR_TYPE_LOOKUP_CODE not in  ('PARTENAIRE','EXTERNAL  PARTNER')
        AND PV.ATTRIBUTE2 IS NOT NULL
        AND PV.ATTRIBUTE2 not in ('0','0000'))
   AND EXISTS (SELECT NULL
                 FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
                WHERE PV.VENDOR_ID = PVSA.VENDOR_ID)
--UNION ALL
--/* 03 DAS2 sans site de déclaration */
--SELECT /*+ FIRST_ROWS */ '03_DAS2_SANS_SITE_DE_DECLARATION',
--       PV.SEGMENT1,
--       PV.VENDOR_NAME,
--       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
--       PV.TYPE_1099,
--       PV.END_DATE_ACTIVE,
--       FU.USER_NAME,
--       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
--       PV.CREATION_DATE,
--       FU1.USER_NAME,
--       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
--       PV.LAST_UPDATE_DATE
--  FROM AP.AP_SUPPLIERS PV,
--       APPLSYS.FND_USER FU,
--       APPLSYS.FND_USER FU1
-- WHERE (PV.END_DATE_ACTIVE > SYSDATE
--         OR PV.END_DATE_ACTIVE IS NULL)
--   AND PV.FEDERAL_REPORTABLE_FLAG = 'Y'
--   AND PV.VENDOR_ID NOT IN (SELECT PVSA.VENDOR_ID
--                              FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
--                             WHERE PVSA.VENDOR_ID = PV.VENDOR_ID
--                               AND PVSA.TAX_REPORTING_SITE_FLAG = 'Y')
--   AND FU1.USER_ID = PV.LAST_UPDATED_BY
--   AND FU.USER_ID = PV.CREATED_BY
UNION ALL
/* 04 Pas de type fourn */
SELECT /*+ INDEX_DESC(FU1) */ '04_PAS_DE_TYPE_FOURNISSEUR',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.PAY_GROUP_LOOKUP_CODE,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
        inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PV.CREATED_BY  
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE (PV.END_DATE_ACTIVE > SYSDATE
         OR PV.END_DATE_ACTIVE IS NULL)
   AND PV.VENDOR_TYPE_LOOKUP_CODE IS NULL
   AND EXISTS (SELECT NULL
                 FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
                WHERE PV.VENDOR_ID = PVSA.VENDOR_ID)
UNION ALL
/* 05 Condition de paiement */
SELECT /*+ FIRST_ROWS */ '05_CONDITION_DE_PAIEMENT_>60J_ET INTRACOM_FR',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       ATT.NAME || ' ; ' || PV.VAT_REGISTRATION_NUM,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
     inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
     inner join AP.AP_TERMS_TL ATT on ATT.TERM_ID = PV.TERMS_ID
     inner join APPLSYS.FND_USER FU on FU.USER_ID = PV.CREATED_BY  
     inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE (PV.END_DATE_ACTIVE > SYSDATE
         OR PV.END_DATE_ACTIVE IS NULL)
   AND PV.TERMS_ID IN (10005, 10006, 10008, 10009)
   AND ATT.LANGUAGE = 'F'
   AND SUBSTR(PV.VAT_REGISTRATION_NUM, 1, 2) = 'FR'
   AND EXISTS (SELECT NULL
                 FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
                WHERE PV.VENDOR_ID = PVSA.VENDOR_ID)
UNION ALL
/* 06 Siren non valide */
SELECT '06_SIREN_NON_VALIDE',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.NUM_1099
       || ' Ctrl : '
       || (  TO_NUMBER (SUBSTR (PV.NUM_1099, 1, 1))
           + TO_NUMBER (SUBSTR (PV.NUM_1099, 3, 1))
           + TO_NUMBER (SUBSTR (PV.NUM_1099, 5, 1))
           + TO_NUMBER (SUBSTR (PV.NUM_1099, 7, 1))
           + TO_NUMBER (SUBSTR (PV.NUM_1099, 9, 1))
           + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 2, 1)) * 2), 1, 1)
           + NVL (
                SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 2, 1)) * 2), 2, 1),
                0)
           + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 4, 1)) * 2), 1, 1)
           + NVL (
                SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 4, 1)) * 2), 2, 1),
                0)
           + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 6, 1)) * 2), 1, 1)
           + NVL (
                SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 6, 1)) * 2), 2, 1),
                0)
           + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 8, 1)) * 2), 1, 1)
           + NVL (
                SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 8, 1)) * 2), 2, 1),
                0)),
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
      inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
      INNER JOIN APPLSYS.FND_USER FU
          ON FU.USER_ID = PV.CREATED_BY
       INNER JOIN APPLSYS.FND_USER FU1
          ON FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE     (PV.END_DATE_ACTIVE > SYSDATE OR PV.END_DATE_ACTIVE IS NULL)
       and length(PV.NUM_1099) = 9
       and LENGTH(TRIM(TRANSLATE(PV.NUM_1099, ' +-.0123456789',' ')))=0
       AND MOD (
                TO_NUMBER (SUBSTR (PV.NUM_1099, 1, 1))
              + TO_NUMBER (SUBSTR (PV.NUM_1099, 3, 1))
              + TO_NUMBER (SUBSTR (PV.NUM_1099, 5, 1))
              + TO_NUMBER (SUBSTR (PV.NUM_1099, 7, 1))
              + TO_NUMBER (SUBSTR (PV.NUM_1099, 9, 1))
              + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 2, 1)) * 2), 1, 1)
              + NVL (
                   SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 2, 1)) * 2),
                           2,
                           1),
                   0)
              + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 4, 1)) * 2), 1, 1)
              + NVL (
                   SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 4, 1)) * 2),
                           2,
                           1),
                   0)
              + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 6, 1)) * 2), 1, 1)
              + NVL (
                   SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 6, 1)) * 2),
                           2,
                           1),
                   0)
              + SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 8, 1)) * 2), 1, 1)
              + NVL (
                   SUBSTR ( (TO_NUMBER (SUBSTR (PV.NUM_1099, 8, 1)) * 2),
                           2,
                           1),
                   0),
              10) <> 0
UNION ALL
/* 07 Classif Achat non valide */
--SELECT /*+ FIRST_ROWS */ '07_CLASSIFICATION_ACHAT_NON_VALIDE' ,
--       PV.SEGMENT1 ,
--       PV.VENDOR_NAME ,
--       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
--       PV.ATTRIBUTE8,
--       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
--       PV.END_DATE_ACTIVE ,
--       FU.USER_NAME ,
--       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION) ,
--       PV.CREATION_DATE ,
--       FU1.USER_NAME ,
--       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION) ,
--       PV.LAST_UPDATE_DATE  
--  FROM AP.AP_SUPPLIERS PV
--      inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
--      INNER JOIN APPLSYS.FND_USER FU ON FU.USER_ID = PV.CREATED_BY
--       INNER JOIN APPLSYS.FND_USER FU1 ON FU1.USER_ID = PV.LAST_UPDATED_BY
-- WHERE (PV.END_DATE_ACTIVE > SYSDATE
--         OR PV.END_DATE_ACTIVE IS NULL)
--   AND PV.ATTRIBUTE8 is null
--UNION ALL
/* 08 Nombre de SIREN > 1 */
SELECT '08_NOMBRE_DE_SIREN_>_1',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.NUM_1099||' Nombre : '||dbl.nbre||' Solde : '||solde.solde,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
FROM AP.AP_SUPPLIERS PV
     inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
     INNER JOIN APPLSYS.FND_USER FU ON FU.USER_ID = PV.CREATED_BY
     INNER JOIN APPLSYS.FND_USER FU1 ON FU1.USER_ID = PV.LAST_UPDATED_BY
     inner join dbl on dbl.NUM_1099 = PV.NUM_1099
     left outer join solde on solde.vendor_id = PV.VENDOR_ID
union all
/* 09 Classe de règlemen non validet */
SELECT /*+ FIRST_ROWS */ '09_CLASSE_RGLT_NON_VALIDE',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null),
       PV.PAY_GROUP_LOOKUP_CODE,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PV.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE (PV.END_DATE_ACTIVE > SYSDATE
         OR PV.END_DATE_ACTIVE IS NULL)
   AND PV.PAY_GROUP_LOOKUP_CODE NOT IN ('EMPLOYE','GROUPEDKA','GROUPEHORSDKA','TIERS')
   AND EXISTS (SELECT NULL
                 FROM APPS.AP_SUPPLIER_SITES_ALL PVSA
                WHERE PV.VENDOR_ID = PVSA.VENDOR_ID)
UNION ALL
/* 10 Siren non valide */
SELECT '10_SIREN_INCORRECT',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn",
       PV.NUM_1099,
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       INNER JOIN APPLSYS.FND_USER FU
          ON FU.USER_ID = PV.CREATED_BY
       INNER JOIN APPLSYS.FND_USER FU1
          ON FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE     (PV.END_DATE_ACTIVE > SYSDATE OR PV.END_DATE_ACTIVE IS NULL)
       and length(PV.NUM_1099) <> 9
--       and LENGTH(TRIM(TRANSLATE(PV.NUM_1099, ' +-.0123456789',' ')))<>0
       and PV.NUM_1099 <> 'PROVISOIRE'
UNION ALL
/* 11 Nom fournisseur troip long */
SELECT '11_NOM_FOURNISSEUR_>80_CAR',
       PV.SEGMENT1,
       PV.VENDOR_NAME,
       decode(PV.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) ,
       to_char(length(PV.VENDOR_NAME)),
       decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS),
       PV.END_DATE_ACTIVE,
       FU.USER_NAME,
       decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION),
       PV.CREATION_DATE,
       FU1.USER_NAME,
       decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION),
       PV.LAST_UPDATE_DATE
  FROM AP.AP_SUPPLIERS PV
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       INNER JOIN APPLSYS.FND_USER FU
          ON FU.USER_ID = PV.CREATED_BY
       INNER JOIN APPLSYS.FND_USER FU1
          ON FU1.USER_ID = PV.LAST_UPDATED_BY
 WHERE     (PV.END_DATE_ACTIVE > SYSDATE OR PV.END_DATE_ACTIVE IS NULL)
       and length(PV.VENDOR_NAME) > 80
union all
/* 13 Fournisseur UE et num intracommunaitaire FR */
select '13_FOURN_UE_ET_INTRACOM_FR'
       ,PV.SEGMENT1
       ,PV.VENDOR_NAME
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employé',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,PVSA.COUNTRY||'.'||PV.VAT_REGISTRATION_NUM||'.'||FT.ALTERNATE_TERRITORY_CODE
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = PVSA.COUNTRY
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and (FT.ALTERNATE_TERRITORY_CODE is not null and FT.ALTERNATE_TERRITORY_CODE <>  'FR'and FT.ALTERNATE_TERRITORY_CODE <>  'MC')
  and substr(PV.VAT_REGISTRATION_NUM,1,2) = 'FR'
  and substr(PV.VAT_REGISTRATION_NUM,1,2) <> FT.ALTERNATE_TERRITORY_CODE
union all
/* 12 Fournisseur UE et num intracommunaitaire FR */
select '12_PARTIE_UE_ET_INTRACOM_FR'
       ,ASU.SEGMENT1
       ,ASU.VENDOR_NAME
       ,decode(ASU.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(ASU.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,HP.COUNTRY||'.'||HP.TAX_REFERENCE||'.'||FT.ALTERNATE_TERRITORY_CODE
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
      ,ASU.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,ASU.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,ASU.LAST_UPDATE_DATE  
from AR.HZ_PARTIES HP
  inner join AP.AP_SUPPLIERS ASU on ASU.PARTY_ID = HP.PARTY_ID
  inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = HP.COUNTRY
  inner join APPLSYS.FND_USER FU on FU.USER_ID=HP.CREATED_BY
  inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=HP.LAST_UPDATED_BY
where ASU.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and (FT.ALTERNATE_TERRITORY_CODE is not null and FT.ALTERNATE_TERRITORY_CODE <>  'FR'and FT.ALTERNATE_TERRITORY_CODE <>  'MC')
  and substr(HP.TAX_REFERENCE,1,2) = 'FR'
  and substr(HP.TAX_REFERENCE,1,2) <> FT.ALTERNATE_TERRITORY_CODE
union all
/* 15 Fournisseur UE et pas de num intracommunaitaire */
select '15_FOURN_UE_ET_PAS_DE_NUM_INTRACOM'
       ,ASU.SEGMENT1
       ,ASU.VENDOR_NAME
       ,decode(ASU.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(ASU.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,HP.COUNTRY||'.'||FT.ALTERNATE_TERRITORY_CODE
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,ASU.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,HP.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,HP.LAST_UPDATE_DATE
from AR.HZ_PARTIES HP
  inner join AP.AP_SUPPLIERS ASU on ASU.PARTY_ID = HP.PARTY_ID
  inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = HP.COUNTRY
  inner join APPLSYS.FND_USER FU on FU.USER_ID=HP.CREATED_BY
  inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=HP.LAST_UPDATED_BY
where ASU.END_DATE_ACTIVE > sysdate or ASU.END_DATE_ACTIVE is null
  and ASU.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and HP.COUNTRY <> 'FR'
  and FT.ALTERNATE_TERRITORY_CODE is not null
  and HP.TAX_REFERENCE is null
union all
/* 16 Fournisseur UE et num intracommunaitaire divergeant */
select '16_FOURN_UE_ET_PAYS_INTRACOM_DIVERGEANT'
       ,ASU.SEGMENT1
       ,ASU.VENDOR_NAME
       ,decode(ASU.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(ASU.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,HP.COUNTRY||'.'||HP.TAX_REFERENCE||'.'||FT.ALTERNATE_TERRITORY_CODE
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,ASU.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,HP.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,HP.LAST_UPDATE_DATE
from AR.HZ_PARTIES HP
  inner join AP.AP_SUPPLIERS ASU on ASU.PARTY_ID = HP.PARTY_ID
  inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = HP.COUNTRY
  inner join APPLSYS.FND_USER FU on FU.USER_ID=HP.CREATED_BY
  inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=HP.LAST_UPDATED_BY
where ASU.END_DATE_ACTIVE > sysdate or ASU.END_DATE_ACTIVE is null
  and ASU.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and (FT.ALTERNATE_TERRITORY_CODE is not null and FT.ALTERNATE_TERRITORY_CODE <>  'FR')
  and substr(HP.TAX_REFERENCE,1,2) <> 'FR'
  and substr(HP.TAX_REFERENCE,1,2) <> FT.ALTERNATE_TERRITORY_CODE
union all
/* 17 Fournisseur BE et num intracommunaitaire faux */
select '17_FOURN_BE_ET_INTRACOM_FAUX'
       ,ASU.SEGMENT1
       ,ASU.VENDOR_NAME
       ,decode(ASU.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(ASU.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
      ,case when length(replace(HP.TAX_REFERENCE,' ','')) = 11
                then HP.COUNTRY||'.'||replace(HP.TAX_REFERENCE,' ','')||'.'||(97-mod(to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),3,7)),97))||'.'||FT.ALTERNATE_TERRITORY_CODE
                when length(replace(HP.TAX_REFERENCE,' ','')) = 12
                then HP.COUNTRY||'.'||replace(HP.TAX_REFERENCE,' ','')||'.'||(97-mod(to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),3,8)),97))||'.'||FT.ALTERNATE_TERRITORY_CODE
                else HP.COUNTRY||'.'||replace(HP.TAX_REFERENCE,' ','')||'.'||'N/A'||'.'||FT.ALTERNATE_TERRITORY_CODE
        end
      ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
      ,ASU.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,HP.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,HP.LAST_UPDATE_DATE
from AR.HZ_PARTIES HP
  inner join AP.AP_SUPPLIERS ASU on ASU.PARTY_ID = HP.PARTY_ID
  inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = HP.COUNTRY
  inner join APPLSYS.FND_USER FU on FU.USER_ID=HP.CREATED_BY
  inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=HP.LAST_UPDATED_BY
where ASU.END_DATE_ACTIVE > sysdate or ASU.END_DATE_ACTIVE is null
  and ASU.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and FT.ALTERNATE_TERRITORY_CODE = 'BE'
  and substr(HP.TAX_REFERENCE,1,2) = 'BE'
  and (
         (length(replace(HP.TAX_REFERENCE,' ','')) < 11 or length (replace(HP.TAX_REFERENCE,' ','')) > 12)
     or  (length(replace(HP.TAX_REFERENCE,' ','')) = 11 and to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),10,2)) <> (97-mod(to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),3,7)),97)))
     or  (length(replace(HP.TAX_REFERENCE,' ','')) = 12 and to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),11,2)) <> (97-mod(to_number(regexp_substr(replace(HP.TAX_REFERENCE,' ',''),3,8)),97)))
           )
union all
/* 18 Format num intracommunaitaire faux */
select '18_FORMAT_INTRACOM_FAUX'
       ,ASU.SEGMENT1
       ,ASU.VENDOR_NAME
       ,decode(ASU.VENDOR_TYPE_LOOKUP_CODE,'EMPLOYEE','Employé','EXTERNAL  PARTNER','Fournisseur Groupe Externe','FACTOR','Fournisseur Factor','PARTENAIRE','FFournisseur Groupe Dalkia','VENDOR','Fournisseur',Null)||decode(ASU.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,HP.TAX_REFERENCE||' - Nbre car : '||length(HP.TAX_REFERENCE)
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,ASU.END_DATE_ACTIVE
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,HP.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,HP.LAST_UPDATE_DATE
from AR.HZ_PARTIES HP
  inner join AP.AP_SUPPLIERS ASU on ASU.PARTY_ID = HP.PARTY_ID
  inner join APPLSYS.FND_TERRITORIES FT on FT.TERRITORY_CODE = HP.COUNTRY
  inner join APPLSYS.FND_USER FU on FU.USER_ID=HP.CREATED_BY
  inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=HP.LAST_UPDATED_BY
where ASU.END_DATE_ACTIVE > sysdate or ASU.END_DATE_ACTIVE is null
  and ASU.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and ((substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) in ('DE','CY','ES','EE','EL','PT','GB') and length(HP.TAX_REFERENCE) <> 11)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,3) = 'ATU' and length(HP.TAX_REFERENCE) <> 11)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,3) = 'BE0' and length(HP.TAX_REFERENCE) <> 12)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'BG' and (length(HP.TAX_REFERENCE) < 11 or length(HP.TAX_REFERENCE) > 12))
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) in ('HR','FR','IT','LV') and length(HP.TAX_REFERENCE) <> 13)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) in ('DK','FI','HU','LU','MT','SI') and length(HP.TAX_REFERENCE) <> 10)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'IE' and (length(HP.TAX_REFERENCE) < 10 or length(HP.TAX_REFERENCE) > 11))
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'LT' and (length(HP.TAX_REFERENCE) <> 11 or length(HP.TAX_REFERENCE) <> 14))
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'NL' and length(HP.TAX_REFERENCE) <> 14)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) in ('PL','SK') and length(HP.TAX_REFERENCE) <> 12)
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'CZ' and (length(HP.TAX_REFERENCE) < 10 or length(HP.TAX_REFERENCE) > 12))
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'RO' and (length(HP.TAX_REFERENCE) < 4 or length(HP.TAX_REFERENCE) > 12))
   or  (substr(nvl(HP.TAX_REFERENCE,'XX'),1,2) = 'SE' and length(HP.TAX_REFERENCE) <> 14 and substr(HP.TAX_REFERENCE,13,2) <> '01') )
ORDER BY 2, 1;
