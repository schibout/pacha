SELECT DISTINCT aps.creation_date Date_creation_Fournisseur,
       SUBSTR (HAOU.NAME, 1, 3)
           "Région Site Fournisseur",
       SUBSTR (HAOU.NAME, 4, 4)
           "Société Site Fournisseur",
       APS.VENDOR_NAME
           "Fournisseur",
       APS.SEGMENT1
           "Code",
       APS.END_DATE_ACTIVE "Désactivé le",	
       APS.VENDOR_TYPE_LOOKUP_CODE
           "Type fournisseur_Entete" --     ,APS.PAY_GROUP_LOOKUP_CODE "Type fournisseur_Entete"
                                                       --     ,aps.employee_id
       ,
       APS.ATTRIBUTE2
           "Code Partenaire_Entete",
       APS.PAY_GROUP_LOOKUP_CODE
           "Classe_Rglt_Entete_Fournisseur",
       PARTY.JGZZ_FISCAL_CODE
           "Id fiscal",
       PARTY.TAX_REFERENCE
           "Numéro Intracom",
       HPS.PARTY_SITE_NAME
           "Nom_Entete",
       APSA.VENDOR_SITE_CODE
           "Site",
       APSA.VENDOR_SITE_ID
           "Vendor_Site_ID",
       APSA.INACTIVE_DATE
           "Date_Désactivation_Site",
       DECODE (HPSU.SITE_USE_TYPE, NULL, 'N', 'Y')
           "Site_Règlement_Entête",
       APSA.PAY_SITE_FLAG
           "Site_Règlement",
       APS.ATTRIBUTE1
           "Fournisseur de services",
       APS.ATTRIBUTE3
           "Fournisseurs_Combustibles",
       APS.ATTRIBUTE5
           "Fournisseur de véhicule",
       APS.ATTRIBUTE8
           "Classification_Achats",
       APSA.PAY_GROUP_LOOKUP_CODE
           "Type fournisseur_Site",
       PAYEE.DEFAULT_PAYMENT_METHOD_CODE
           "MODE_REGLEMENT_SITE_PAR_DEFAUT",
       PMT_MTHDS.PAYMENT_METHOD_CODE
           "MODE_REGLEMENT_SITE",
       APT.NAME
           "Condition_Reglement",
       APSA.AUTO_TAX_CALC_FLAG,
       APS.OFFSET_TAX_FLAG
           AS AUTORISÉ_TVA_INTRACOM_FRS,
       APSA.OFFSET_TAX_FLAG
           AS AUTORISÉ_TVA_INTRACOM_SITE,
       APSA.SUPPLIER_NOTIF_METHOD,
       DECODE (HPS.STATUS,  'A', 'Actif',  'I', 'Inactif',  '')
           "Statut Site",
       GCC1.SEGMENT1
           "CCF_Sté",
       GCC1.SEGMENT2
           "CCF_Région",
       GCC1.SEGMENT3
           "CCF_Cpte Local",
       GCC1.SEGMENT4
           "CCF_Cpte Groupe",
       GCC1.SEGMENT5
           "CCF_Code Part.",
       SUBSTR (GCC1.SEGMENT5, 4, 4)
           "CCF_Code Part.2",
       IEBA.IBAN,
       IEBA.BANK_ACCOUNT_NUM,
       A2.START_DATE
           "Date début",
       A2.END_DATE
           "Date fin",
       IEBA.END_DATE
           "Date fin panneau détails",
       A2.ORDER_OF_PREFERENCE
           "Priorité",
       APSA.ATTRIBUTE5
           "CUF FACTOR",
       DECODE (RELATION.RELATIONSHIP_ID, NULL, 'N', 'Y')
           "RELATION FACTOR",
       DECODE (APSA.MATCH_OPTION,  'P', 'Commande',  'R', 'Réception',  '')
           "Option rapprochement",
       APSA.INVOICE_CURRENCY_CODE
           "Devise Facturation",
       APSA.PAYMENT_CURRENCY_CODE
           "Devise Reglement",
       APSA.ADDRESS_LINE1 "Ligne adresse 1",
       APSA.ZIP "Code Postal",
       APSA.CITY "Ville",
       APSA.PHONE "Tel",
       APSA.EMAIL_ADDRESS "Mail commande",
       APS.ATTRIBUTE8 "Famille" ,
       PAYEE.REMIT_ADVICE_EMAIL "Mail virement",
       aps.HOLD_ALL_PAYMENTS_FLAG BLOCAGE_TTES_FACTURES_FRS_ENTETE,
aps.HOLD_UNMATCHED_INVOICES_FLAG BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_ENTETE,
aps.HOLD_FUTURE_PAYMENTS_FLAG BLOCAGE_FACTURES_NON_VALIDES_FRS_ENTETE,
aps.HOLD_REASON MOTIF_BLOCAGE_FRS_ENTETE,                         
apsa.HOLD_ALL_PAYMENTS_FLAG BLOCAGE_TTES_FACTURES_FRS_SITE,
apsa.HOLD_UNMATCHED_INVOICES_FLAG BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_SITE,
apsa.HOLD_FUTURE_PAYMENTS_FLAG BLOCAGE_FACTURES_NON_VALIDES_FRS_SITE,
apsa.HOLD_REASON MOTIF_BLOCAGE_FRS_SITE,
       asp2.Vendor_name Nom_FACTOR,
       apsa2.vendor_site_code SITE_FACTOR,
       RELATION.from_date DEB_RELATION,
       RELATION.from_date FIN_RELATION,
       IEBA2.IBAN IBAN_FACTOR,
       nvl(relation.primary_flag, 'N') PRINCIPALE_FACTOR,
       relation.ADDITIONAL_INFORMATION "INFORMATION COMPLEMENTAIRE",
       apsa.last_update_date Date_dernière_MAJ,
       (select description from fnd_user u where u.user_id = apsa.last_updated_by)  User_Derniere_MAJ
  FROM AP.AP_SUPPLIERS  APS
       JOIN APPS.HZ_PARTIES PARTY ON APS.PARTY_ID = PARTY.PARTY_ID 
       LEFT OUTER JOIN AP.AP_SUPPLIER_SITES_ALL APSA
           ON APS.VENDOR_ID = APSA.VENDOR_ID --- and aps.attribute3 ='Y' --- fournisseur combustible a Oui
       LEFT OUTER JOIN PER_ALL_PEOPLE_F PAPF
           ON APS.EMPLOYEE_ID = PAPF.PERSON_ID
       LEFT OUTER JOIN HZ_PARTY_SITES HPS
           ON APSA.PARTY_SITE_ID = HPS.PARTY_SITE_ID
       LEFT OUTER JOIN HZ_PARTY_SITE_USES HPSU
           ON HPSU.PARTY_SITE_ID = APSA.PARTY_SITE_ID
       LEFT OUTER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU
           ON HAOU.ORGANIZATION_ID = APSA.ORG_ID
       LEFT OUTER JOIN APPS.GL_CODE_COMBINATIONS GCC1
           ON APSA.ACCTS_PAY_CODE_COMBINATION_ID = GCC1.CODE_COMBINATION_ID
       LEFT OUTER JOIN AP_TERMS APT ON APSA.TERMS_ID = APT.TERM_ID
       LEFT OUTER JOIN IBY_EXTERNAL_PAYEES_ALL PAYEE
           ON PAYEE.SUPPLIER_SITE_ID = APSA.VENDOR_SITE_ID
       LEFT OUTER JOIN IBY_PMT_INSTR_USES_ALL A2
           ON     A2.EXT_PMT_PARTY_ID = PAYEE.EXT_PAYEE_ID
              AND A2.PAYMENT_FUNCTION = 'PAYABLES_DISB'
       LEFT OUTER JOIN IBY_EXT_BANK_ACCOUNTS IEBA
           ON A2.INSTRUMENT_ID = IEBA.EXT_BANK_ACCOUNT_ID
       LEFT OUTER JOIN APPS.IBY_EXT_PARTY_PMT_MTHDS PMT_MTHDS
           ON PMT_MTHDS.EXT_PMT_PARTY_ID = PAYEE.EXT_PAYEE_ID
       LEFT OUTER JOIN APPS.IBY_EXT_PAYEE_RELATIONSHIPS RELATION
           ON (    RELATION.PARTY_ID = APS.PARTY_ID
               AND RELATION.SUPPLIER_SITE_ID = APSA.VENDOR_SITE_ID)
	  LEFT OUTER JOIN AP_supplier_sites_all        apsa2
       on apsa2.vendor_site_id  = RELATION.remit_supplier_site_id
       left outer join ap_suppliers asp2 on asp2.vendor_id = apsa2.vendor_id
         LEFT OUTER JOIN IBY_EXTERNAL_PAYEES_ALL PAYEE2
           ON PAYEE2.SUPPLIER_SITE_ID = APSA2.VENDOR_SITE_ID
       LEFT OUTER JOIN IBY_PMT_INSTR_USES_ALL A3
           ON     A3.EXT_PMT_PARTY_ID = PAYEE2.EXT_PAYEE_ID
              AND A3.PAYMENT_FUNCTION = 'PAYABLES_DISB'
       LEFT OUTER JOIN IBY_EXT_BANK_ACCOUNTS IEBA2
           ON A3.INSTRUMENT_ID = IEBA2.EXT_BANK_ACCOUNT_ID
 WHERE     1 = 1
       --- and aps.segment1 = '36337'
       --Condition Paiement Four par defaut
       AND NVL (PMT_MTHDS.PRIMARY_FLAG, 'Y') = 'Y'
       AND APS.END_DATE_ACTIVE IS NULL
       AND NVL (PMT_MTHDS.INACTIVE_DATE, SYSDATE + 1) > SYSDATE
       --Condition Relation Factor
       AND NVL (RELATION.ACTIVE, 'Y') = 'Y'
       AND NVL (RELATION.TO_DATE, SYSDATE + 1) > SYSDATE