SELECT T1.INVOICE_ID,
       AP_INVOICES_PKG.GET_POSTING_STATUS (T1.INVOICE_ID)
           AS COMPTA,         
       DECODE (AP_INVOICES_PKG.GET_POSTING_STATUS (T1.INVOICE_ID),
               'Y', 'Comptabilisé',
               'N', 'Non Comptabilisé',
               'P', 'Partiellement Compta',
               '')
           AS COMPTABILISATION,
       AP_INVOICES_PKG.GET_APPROVAL_STATUS (T1.INVOICE_ID,
                                            T1.INVOICE_AMOUNT,
                                            T1.PAYMENT_STATUS_FLAG,
                                            T1.INVOICE_TYPE_LOOKUP_CODE)
           AS STATUT_VALIDATION,
       DECODE (AP_INVOICES_PKG.GET_APPROVAL_STATUS (
                   T1.INVOICE_ID,
                   T1.INVOICE_AMOUNT,
                   T1.PAYMENT_STATUS_FLAG,
                   T1.INVOICE_TYPE_LOOKUP_CODE),
               'APPROVED', 'Validé',
               'NEEDS REAPPROVAL', 'A REVALIDER',
               'NEVER APPROVED', 'JAMAIS VALIDÉ',
               'UNPAID', 'NON REGLÉ',
               '')
           AS LIBELLÉ_STATUT_VALIDATION,
       DECODE (AP_INVOICES_PKG.SELECTED_FOR_PAYMENT_FLAG (T1.INVOICE_ID),
               'Y', 'OUI',
               'NON')
           AS "Sélectionnée pour règlement",
       T1.*

  FROM (  SELECT DISTINCT
                 API.INVOICE_ID,                                    --=3512800
                 API.SOURCE,
                 API.ATTRIBUTE9,
                 SUBSTR (UO.NAME, 1, 3)
                     AS REGION,
                 SUBSTR (UO.NAME, 4, 4)
                     AS CODE_SOCIETE,
                 GLL.NAME
                     AS SOCIETE,
                 DECODE (APPSA.PAYMENT_METHOD_CODE,
                         'WIRE', 'PRELEVEMENT',
                         'EFT', 'VIREMENT ELECTRONIQUE',
                         'CHECK', 'CHEQUES',
                         'OUTSOURCED_CHECK', 'CHEQUE EXTERNALISE',
                         APPSA.PAYMENT_METHOD_CODE)
                     AS MODE_REGLEMENT_FACTURE,

                 API.INVOICE_NUM
                     AS NUMERO_FACTURE,
                 API.DESCRIPTION
                     AS DESCRIPTION_FACTURE,
                 API.DOC_SEQUENCE_VALUE
                     AS NUMERO_CHRONO,
                 API.INVOICE_TYPE_LOOKUP_CODE
                     AS TYPE_FACTURE,
                 API.ATTRIBUTE13
                     AS NO_COMMANDE_XEROX,
                 APS.VENDOR_NAME
                     AS FOURNISSEUR,
                 APS.SEGMENT1
                     AS CODE_FOURNISSEUR,
                 APSS.VENDOR_SITE_CODE
                     AS CODE_SITE,
                 APSS.VENDOR_SITE_ID
                     AS VENDOR_SITE_ID,
                 APSS.ATTRIBUTE4
                     AS IVALUA_SITE_ID,
                 (SELECT SITE_REF.VENDOR_SITE_ID
                    FROM AP_SUPPLIER_SITES_ALL SITE_REF
                         JOIN HR_ORGANIZATION_UNITS UO_REF
                             ON     UO_REF.ORGANIZATION_ID = SITE_REF.ORG_ID
                                AND UO_REF.NAME = 'REF9999'
                   WHERE SITE_REF.PARTY_SITE_ID = APSS.PARTY_SITE_ID)
                     AS REF_SITE_ID,
                 DECODE (PMT_MTHDS.PAYMENT_METHOD_CODE,
                         'WIRE', 'PRELEVEMENT',
                         'EFT', 'VIREMENT ELECTRONIQUE',
                         'CHECK', 'CHEQUES',
                         'OUTSOURCED_CHECK', 'CHEQUE EXTERNALISE',
                         'NULL')
                     MODE_REGLEMENT_SITE,
                 APSS.PAY_SITE_FLAG
                     AS SITE_RGLT,
                 API.INVOICE_DATE
                     AS DATE_FACTURE,
                 APPSA.DUE_DATE
                     AS DATE_ECHEANCE,
                 APPSA.PAYMENT_PRIORITY
                     AS PRIORITE_REGLT,
                 API.CREATION_DATE
                     AS DATE_CREATION_FACTURE,
                 FU.USER_NAME
                     AS UTILISATEUR_CREATION_FACTURE,
                 PAPF.FULL_NAME
                     AS EMPLOYE_CREATION_FACTURE,
                 API.WFAPPROVAL_STATUS
                     STATUT,
                 (SELECT DISTINCT LV.MEANING
                    FROM FND_LOOKUP_VALUES LV
                   WHERE     LV.LANGUAGE = 'F'
                         AND LV.VIEW_APPLICATION_ID = 200
                         AND LV.LOOKUP_TYPE = 'AP_WFAPPROVAL_STATUS'
                         AND LV.LOOKUP_CODE = API.WFAPPROVAL_STATUS)
                     AS STATUT_APPROBATION_LIBELLE,
                 API.ATTRIBUTE3
                     AS IMAGES_XEROX,
                 (SELECT (COUNT (HOLD_ID))
                    FROM AP_HOLDS_ALL
                   WHERE INVOICE_ID = API.INVOICE_ID AND RELEASE_REASON IS NULL)
                     AS NB_BLOCAGES_FACTURE_RESTANTS,
                 (SELECT (COUNT (HOLD_ID))
                    FROM AP_HOLDS_ALL
                   WHERE     INVOICE_ID = API.INVOICE_ID
                         AND RELEASE_REASON IS NULL
                         AND ATTRIBUTE4 = 'Y')
                     AS NB_BLOCAGES_IVALUA_RESTANTS,
                 (SELECT (COUNT (HOLD_ID))
                    FROM AP_HOLDS_ALL
                   WHERE     INVOICE_ID = API.INVOICE_ID
                         AND RELEASE_REASON IS NULL
                         AND HOLD_LOOKUP_CODE = 'Blocage Fres Affact')
                     AS NB_BLOCAGES_AFF_RESTANT,
 		(SELECT (COUNT (HOLD_ID))
                    FROM AP_HOLDS_ALL
                   WHERE     INVOICE_ID = API.INVOICE_ID
                         AND  HOLD_LOOKUP_CODE = 'Blocage Fres Affact')
                     AS NB_BLOCAGES_AFFACTURAGE,
                 CASE
                     WHEN EXISTS
                              (SELECT 'X'
                                 FROM AP_HOLDS_ALL
                                WHERE     INVOICE_ID = API.INVOICE_ID
                                      AND UPPER (HOLD_LOOKUP_CODE) LIKE
                                              '%LITIGE%'
                                      AND RELEASE_REASON IS NULL)
                     THEN
                         'OUI'
                     ELSE
                         'NON'
                 END
                     AS LITIGE_ACTIF,
                 CASE
                     WHEN EXISTS
                              (SELECT 'X'
                                 FROM AP_HOLDS_ALL
                                WHERE     INVOICE_ID = API.INVOICE_ID
                                      AND ATTRIBUTE4 = 'Y'
                                      AND RELEASE_REASON IS NULL)
                     THEN
                         'OUI'
                     ELSE
                         'NON'
                 END
                     AS BLOCAGE_IVALUA_ACTIF,
                 CASE
                     WHEN EXISTS
                              (SELECT 'X'
                                 FROM FND_ATTACHED_DOCUMENTS FAD
                                WHERE     FAD.PK1_VALUE =
                                          TO_CHAR (API.INVOICE_ID)
                                      AND FAD.ENTITY_NAME = 'AP_INVOICES')
                     THEN
                         'OUI'
                     ELSE
                         'NON'
                 END
                     AS EXIST_IMAGE_FACTURE,
                 (SELECT FDT.DESCRIPTION
                    FROM FND_ATTACHED_DOCUMENTS FAD, FND_DOCUMENTS_TL FDT
                   WHERE     FAD.ENTITY_NAME = 'AP_INVOICES'
                         AND FAD.PK1_VALUE = TO_CHAR (API.INVOICE_ID)
                         AND FDT.LANGUAGE = 'F'
                         AND FDT.DOCUMENT_ID = FAD.DOCUMENT_ID
                         AND ROWNUM = 1)
                     AS NOM_IMAGE,
                 APPSA.HOLD_FLAG
                     AS BLOCAGE_ECHEANCIER,
                 CASE
                     WHEN 1 < (SELECT COUNT (*)
                                 FROM AP_PAYMENT_SCHEDULES_ALL APPSA3
                                WHERE APPSA3.INVOICE_ID = API.INVOICE_ID)
                     THEN
                         'OUI'
                     ELSE
                         'NON'
                 END
                     AS "Etalement Echéancier",
                 API.INVOICE_AMOUNT
                     AS MONTANT_TTC,
                 (SELECT SUM (APID1.AMOUNT)
                    FROM AP_INVOICE_DISTRIBUTIONS_ALL APID1
                   WHERE API.INVOICE_ID = APID1.INVOICE_ID)
                     AS TOTAL_LIGNES,
                 API.AMOUNT_PAID
                     AS MONTANT_RÉGLÉ,
                 APPSA.AMOUNT_REMAINING
                     AS RESTE_DU,
               (SELECT SUM (APPSA2.AMOUNT_REMAINING)
                    FROM AP_PAYMENT_SCHEDULES_ALL APPSA2
                   WHERE     1 = 1
                         AND APPSA2.INVOICE_ID IN
                                 (SELECT INVOICE_ID
                                    FROM AP_INVOICES_ALL API2
                                   WHERE     API.VENDOR_ID = API2.VENDOR_ID
                                         AND API.ORG_ID = API2.ORG_ID))
                     AS SOLDE_COMPTE_FOURNISSEUR,
                 (SELECT SUM (APPSA2.AMOUNT_REMAINING)
                    FROM AP_PAYMENT_SCHEDULES_ALL APPSA2
                   WHERE     1 = 1
                         AND APPSA2.INVOICE_ID IN
                                 (SELECT INVOICE_ID
                                    FROM AP_INVOICES_ALL API2
                                   WHERE     API.VENDOR_ID = API2.VENDOR_ID
                                         AND API.ORG_ID = API2.ORG_ID
                                         AND API.VENDOR_SITE_ID =
                                             API2.VENDOR_SITE_ID))
                     AS SOLDE_COMPTE_FRSS_UO_SITE_RGT,
                 API.PAY_GROUP_LOOKUP_CODE
                     AS TYPE_REGLEMENT,
                 GCC.SEGMENT3
                     AS COMPTE_COLLECTIF,
                 GCC.SEGMENT5
                     AS CODE_PARTENAIRE,
                 IEBA.BANK_ACCOUNT_NAME
                     AS NOM_COMPTE_BANCAIRE,
                 IEBA.BANK_ACCOUNT_NUM
                     AS NUMÉRO_COMPTE_BANCAIRE,
                 IEBA.IBAN
                     AS IBAN,
                 TO_CHAR (IEBA.END_DATE, 'DD/MM/YYYY')
                     DATE_DESACTIVATION_CPTE_SITE,
                 IEBA2.BANK_ACCOUNT_NAME
                     AS NOM_CPTE_BANCAIRE_ECHEANCIER,
                 IEBA2.BANK_ACCOUNT_NUM
                     AS NUM_CPTE_BANCAIRE_ECHEANCIER,
                 TO_CHAR (IEBA2.END_DATE, 'DD/MM/YYYY')
                     DATE_DESACTIVATION_CPTE_ECHEAN,
                     nvl(IEBA2.FOREIGN_PAYMENT_USE_FLAG, 'N') AUTORISE_RGLT_INTERNATIONAUX,
                 API.INVOICE_TYPE_LOOKUP_CODE,
                 API.PAYMENT_STATUS_FLAG,
                 API.INVOICE_AMOUNT,
                 PMT_MTHDS.inactive_date,
                 PMT_MTHDS.primary_flag,
                   case 
       when  EXISTS (select  'X' from ap_invoice_lines_all aila, ap_holds_all aha, po_line_locations_all plla
       where aila.invoice_id =api.invoice_id
       and  aha.invoice_id = api.invoice_id
       and aha.invoice_id = aila.invoice_id

       and aha.hold_lookup_code ='QTY REC'
       and plla.line_location_id = aha.line_location_id
       and aila.po_line_location_id =plla.line_location_id 
       and NOT EXISTS (select 'X' from RCV_TRANSACTIONS a where  plla.po_header_id = a.po_header_id and a.creation_date <= api.creation_date) 

             AND  0 =  (SELECT (COUNT (HOLD_ID))
                   FROM AP_HOLDS_ALL
                   WHERE INVOICE_ID = API.INVOICE_ID
                   and hold_lookup_code <> 'QTY REC')

        )

                  OR    0 =  (SELECT (COUNT (HOLD_ID))
                    FROM AP_HOLDS_ALL aha 
                    WHERE aha.INVOICE_ID = api.invoice_id
                    and aha.creation_date <= api.creation_date +0.5)


       then 'OUI'
       else 'NON'
     end as ByPass_CSP,
      FND_GFM.CONSTRUCT_DOWNLOAD_URL (FND_WEB_CONFIG.GFM_AGENT,

                                           (select fd.media_id  from fnd_attached_documents fad,

                                fnd_documents          fd,

                                fnd_document_datatypes fdd,

                                fnd_documents_tl       fdt

                          where fad.entity_name = 'AP_INVOICES'

                            and fad.document_id = fd.document_id

                            and fd.category_id = 1

                            and fd.datatype_id = fdd.datatype_id

                            and fdd.language = 'F'

                            and fdd.user_name = 'Fichier'

                            and fdt.language = 'F'

                            and fad.document_id = fdt.document_id

                            and fd.document_id = fdt.document_id

                            and fdt.description = 'IMAGE FACTURE'

                            and fad.pk1_value = to_char(api.invoice_id)

                            and rownum =1))  url,
                               (select name from APPS.ap_terms where term_id =api.terms_id ) CONDITION_PAIEMENT  ,
   to_char((select max(aha.last_update_date) from ap_holds_all aha where aha.invoice_id = api.invoice_id and aha.release_lookup_code is not null) ,'DD/MM/YYYY HH24:MI:SS')  DATE_DERNIER_DEBLOCAGE      ,
              A2.END_DATE
           "Date fin Affectation CPTE",
               IEBA2.IBAN
                     AS IBAN_ECHEANCIER, 
                     A3.END_DATE
           "Date fin Affectation CPTE ECHEAN"
            FROM AP_INVOICES_ALL API
               JOIN AP_PAYMENT_SCHEDULES_ALL APPSA
                     ON     API.INVOICE_ID = APPSA.INVOICE_ID 
                 AND APPSA.AMOUNT_REMAINING <> 0
                 and API.SOURCE <> 'SURTAXE' 
                 JOIN AP_SUPPLIERS APS ON API.VENDOR_ID = APS.VENDOR_ID
                 JOIN AP_SUPPLIER_SITES_ALL APSS
                     ON API.VENDOR_SITE_ID = APSS.VENDOR_SITE_ID
                 JOIN HR_ORGANIZATION_UNITS UO
                     ON API.ORG_ID = UO.ORGANIZATION_ID
                 JOIN GL_LEDGERS GLL ON API.SET_OF_BOOKS_ID = GLL.LEDGER_ID
                 JOIN GL_CODE_COMBINATIONS GCC
                     ON API.ACCTS_PAY_CODE_COMBINATION_ID =
                        GCC.CODE_COMBINATION_ID
                 JOIN IBY.IBY_EXTERNAL_PAYEES_ALL IEPA
                     ON IEPA.SUPPLIER_SITE_ID = API.VENDOR_SITE_ID
                 LEFT JOIN APPS.IBY_EXT_PARTY_PMT_MTHDS PMT_MTHDS
                     ON PMT_MTHDS.EXT_PMT_PARTY_ID = IEPA.EXT_PAYEE_ID
                 LEFT JOIN APPS.FND_USER FU ON FU.USER_ID = API.CREATED_BY
                 LEFT JOIN IBY_EXT_BANK_ACCOUNTS IEBA
                     ON API.EXTERNAL_BANK_ACCOUNT_ID = IEBA.EXT_BANK_ACCOUNT_ID
                      LEFT OUTER JOIN IBY_PMT_INSTR_USES_ALL A2
           ON     A2.EXT_PMT_PARTY_ID = IEPA.EXT_PAYEE_ID    and A2.INSTRUMENT_ID = IEBA.EXT_BANK_ACCOUNT_ID AND A2.PAYMENT_FUNCTION = 'PAYABLES_DISB'
                 LEFT JOIN IBY_EXT_BANK_ACCOUNTS IEBA2
                     ON APPSA.EXTERNAL_BANK_ACCOUNT_ID =
                        IEBA2.EXT_BANK_ACCOUNT_ID
                               LEFT OUTER JOIN IBY_PMT_INSTR_USES_ALL A3
           ON     A3.EXT_PMT_PARTY_ID = IEPA.EXT_PAYEE_ID    and A3.INSTRUMENT_ID = IEBA2.EXT_BANK_ACCOUNT_ID AND A3.PAYMENT_FUNCTION = 'PAYABLES_DISB'
                 LEFT JOIN APPS.PER_ALL_PEOPLE_F PAPF
                     ON     PAPF.PERSON_ID = FU.EMPLOYEE_ID
                        AND PAPF.EFFECTIVE_START_DATE =
                            (SELECT MAX (PAPF2.EFFECTIVE_START_DATE)
                               FROM APPS.PER_ALL_PEOPLE_F PAPF2
                              WHERE PAPF2.PERSON_ID = PAPF.PERSON_ID)

           WHERE     1 = 1

                 --CONDITION PAIEMENT FOUR PAR DEFAUT
                 AND NVL (PMT_MTHDS.PRIMARY_FLAG, 'Y') = 'Y'
      AND NVL (PMT_MTHDS.INACTIVE_DATE, SYSDATE + 1) > SYSDATE
                 --AND APS.SEGMENT1 = '58954'
                -- AND API.INVOICE_NUM = '33122859'
        --AND API.INVOICE_ID = 11586
        -- AND UO.NAME = 'DLS0001'
        ORDER BY REGION,
                 SOCIETE,
                 CODE_FOURNISSEUR,
                 NUMERO_FACTURE) T1