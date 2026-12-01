SELECT * FROM (SELECT DISTINCT ERR.PROCESS_REGLEMENT_NAME,
       ERR.TRANSACTION_TYPE,
       ERR.TYPE_REJET,
       ERR.MOTIF_REJET,
       API.INVOICE_ID,
       AP_INVOICES_PKG.GET_POSTING_STATUS (API.INVOICE_ID)
           AS COMPTA,
       DECODE (AP_INVOICES_PKG.GET_POSTING_STATUS (API.INVOICE_ID),
               'Y', 'Comptabilisé',
               'N', 'Non Comptabilisé',
               'P', 'Partiellement Compta',
               '')
           AS LIBELLÉ_STATUT_COMPTA,
       AP_INVOICES_PKG.GET_APPROVAL_STATUS (API.INVOICE_ID,
                                            API.INVOICE_AMOUNT,
                                            API.PAYMENT_STATUS_FLAG,
                                            API.INVOICE_TYPE_LOOKUP_CODE)
           AS STATUT_VALIDATION,
       DECODE (AP_INVOICES_PKG.GET_APPROVAL_STATUS (
                   API.INVOICE_ID,
                   API.INVOICE_AMOUNT,
                   API.PAYMENT_STATUS_FLAG,
                   API.INVOICE_TYPE_LOOKUP_CODE),
               'APPROVED', 'Validé',
               'NEEDS REAPPROVAL', 'A revalider',
               'NEVER APPROVED', 'Jamais validé',
               'UNPAID', 'non reglé',
               '')
           AS LIBELLÉ_STATUT_VALIDATION,
       DECODE (AP_INVOICES_PKG.SELECTED_FOR_PAYMENT_FLAG (API.INVOICE_ID),
               'Y', 'Oui',
               'Non')
           AS "Sélectionnée pour règlement",
       API.SOURCE,
       API.ATTRIBUTE9,
       SUBSTR (UO.NAME, 1, 3)
           AS REGION,
       SUBSTR (UO.NAME, 4, 4)
           AS CODE_SOCIETE,
       GLL.NAME
           AS SOCIETE,
       APPSA.PAYMENT_METHOD_CODE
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
       IEPA.DEFAULT_PAYMENT_METHOD_CODE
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
           AS STATUT,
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
               AND HOLD_LOOKUP_CODE = 'Blocage Fres Affact')
           AS NB_BLOCAGES_AFFACTURAGE,
       CASE
           WHEN EXISTS
                    (SELECT 'X'
                       FROM AP_HOLDS_ALL
                      WHERE     INVOICE_ID = API.INVOICE_ID
                            AND HOLD_LOOKUP_CODE LIKE '%litige%'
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
                       FROM FND_ATTACHED_DOCUMENTS FAD
                      WHERE     FAD.PK1_VALUE = TO_CHAR (API.INVOICE_ID)
                            AND FAD.ENTITY_NAME = 'AP_INVOICES')
           THEN
               'OUI'
           ELSE
               'NON'
       END
           AS EXIST_IMAGE_FACTURE,
       APPSA.HOLD_FLAG
           AS BLOCAGE_ECHEANCIER,
       CASE
           WHEN 1 < (SELECT COUNT (*)
                       FROM AP_PAYMENT_SCHEDULES_ALL APPSA3
                      WHERE APPSA3.INVOICE_ID = API.INVOICE_ID)
           THEN
               'Oui'
           ELSE
               'Non'
       END
           AS "Etalement Echéancier",
       API.INVOICE_AMOUNT
           AS MONTANT_TTC,
       API.AMOUNT_PAID
           AS MONTANT_RÉGLÉ,
       APPSA.AMOUNT_REMAINING
           AS RESTE_DU,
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
       IEBA2.BANK_ACCOUNT_NAME
           AS NOM_CPTE_BANCAIRE_ECHEANCIER,
       IEBA2.BANK_ACCOUNT_NUM
           AS NUM_CPTE_BANCAIRE_ECHEANCIER,
       API.INVOICE_TYPE_LOOKUP_CODE,
       API.PAYMENT_STATUS_FLAG,
       API.INVOICE_AMOUNT
  FROM AP_INVOICES_ALL  API
       JOIN AP_PAYMENT_SCHEDULES_ALL APPSA
           ON   (  API.INVOICE_ID = APPSA.INVOICE_ID
              AND APPSA.AMOUNT_REMAINING <> 0 AND NVL(APPSA.HOLD_FLAG,'N') = 'N')
       JOIN AP_SUPPLIERS APS ON API.VENDOR_ID = APS.VENDOR_ID
       JOIN AP_SUPPLIER_SITES_ALL APSS
           ON API.VENDOR_SITE_ID = APSS.VENDOR_SITE_ID
       JOIN HR_ORGANIZATION_UNITS UO ON API.ORG_ID = UO.ORGANIZATION_ID
       JOIN GL_LEDGERS GLL ON API.SET_OF_BOOKS_ID = GLL.LEDGER_ID
       JOIN GL_CODE_COMBINATIONS GCC
           ON API.ACCTS_PAY_CODE_COMBINATION_ID = GCC.CODE_COMBINATION_ID
       JOIN IBY.IBY_EXTERNAL_PAYEES_ALL IEPA
           ON IEPA.SUPPLIER_SITE_ID = API.VENDOR_SITE_ID
       LEFT JOIN APPS.FND_USER FU ON FU.USER_ID = API.CREATED_BY
       LEFT JOIN IBY_EXT_BANK_ACCOUNTS IEBA
           ON API.EXTERNAL_BANK_ACCOUNT_ID = IEBA.EXT_BANK_ACCOUNT_ID
       LEFT JOIN IBY_EXT_BANK_ACCOUNTS IEBA2
           ON APPSA.EXTERNAL_BANK_ACCOUNT_ID = IEBA2.EXT_BANK_ACCOUNT_ID
       LEFT JOIN APPS.PER_ALL_PEOPLE_F PAPF
           ON     PAPF.PERSON_ID = FU.EMPLOYEE_ID
              AND PAPF.EFFECTIVE_START_DATE =
                  (SELECT MAX (PAPF2.EFFECTIVE_START_DATE)
                     FROM APPS.PER_ALL_PEOPLE_F PAPF2
                    WHERE PAPF2.PERSON_ID = PAPF.PERSON_ID)
       JOIN
       (SELECT IPSR.CALL_APP_PAY_SERVICE_REQ_CODE     PROCESS_REGLEMENT_NAME,
               ITE.TRANSACTION_TYPE,
               ITE.ERROR_TYPE                         TYPE_REJET,
               ITE.ERROR_MESSAGE                      MOTIF_REJET,
               AIA.INVOICE_ID,
               ROW_NUMBER ()
                   OVER (PARTITION BY AIA.INVOICE_ID
                         ORDER BY IPSR.PAYMENT_SERVICE_REQUEST_ID DESC)
                   ORDRE
          FROM AP_INVOICES_ALL  AIA
               JOIN IBY_DOCS_PAYABLE_ALL IDP
                   ON IDP.CALLING_APP_DOC_UNIQUE_REF2 = AIA.INVOICE_ID
               JOIN APPS.IBY_PAY_SERVICE_REQUESTS IPSR
                   ON IPSR.PAYMENT_SERVICE_REQUEST_ID =
                      IDP.PAYMENT_SERVICE_REQUEST_ID
               JOIN IBY_TRANSACTION_ERRORS ITE
                   ON IDP.DOCUMENT_PAYABLE_ID = ITE.TRANSACTION_ID
         WHERE NVL (AIA.PAYMENT_STATUS_FLAG, 'N') <> 'Y'
        UNION
        SELECT IPSR.CALL_APP_PAY_SERVICE_REQ_CODE     PROCESS_REGLEMENT_NAME,
               ITE.TRANSACTION_TYPE,
               ITE.ERROR_TYPE                         TYPE_REJET,
               ITE.ERROR_MESSAGE                      MOTIF_REJET,
               AIA.INVOICE_ID,
               ROW_NUMBER ()
                   OVER (PARTITION BY AIA.INVOICE_ID
                         ORDER BY IPSR.PAYMENT_SERVICE_REQUEST_ID DESC)
                   ORDRE
          FROM AP_INVOICES_ALL  AIA
               JOIN IBY_DOCS_PAYABLE_ALL IDP
                   ON IDP.CALLING_APP_DOC_UNIQUE_REF2 = AIA.INVOICE_ID
               JOIN IBY_PAYMENTS_ALL IPA ON IDP.PAYMENT_ID = IPA.PAYMENT_ID
               JOIN APPS.IBY_PAY_SERVICE_REQUESTS IPSR
                   ON IPSR.PAYMENT_SERVICE_REQUEST_ID =
                      IPA.PAYMENT_SERVICE_REQUEST_ID
               JOIN IBY_TRANSACTION_ERRORS ITE
                   ON IPA.PAYMENT_INSTRUCTION_ID = ITE.TRANSACTION_ID
         WHERE NVL (PAYMENT_STATUS_FLAG, 'N') <> 'Y') ERR
           ON API.INVOICE_ID = ERR.INVOICE_ID AND ERR.ORDRE = 1)
   WHERE 1 = 1
-- AND 
--AND FOURNISSEUR = 'CLIMATELEC'      -- Filter par nom fournisseur
--AND CODE_FOURNISSEUR = ''           -- Filter par numero fournisseur
--AND NUMERO_FACTURE = 'L14315'       -- Filter par numero facture
--AND REGION||CODE_SOCIETE = 'DLS0198'  -- Filter par UO
--AND INVOICE_ID = 2590974
ORDER BY REGION,
         SOCIETE,
         CODE_FOURNISSEUR,
         NUMERO_FACTURE