    SELECT  distinct (aipa.invoice_payment_id) AS INVOICE_PAYMENT_ID,
    
        aca.check_number AS CHECK_NUMBER,
    
        aca.checkrun_name AS CHECKRUN_NAME,
    
        SUBSTR(aca.checkrun_name, 15, 4) AS SOCIETE,
    
        substr(hr.name,1,3) AS REGION,
    
        asa.segment1 AS SEGMENT1,
    
        asa.vendor_name AS VENDOR_NAME,
    
        gcc.segment5 AS SEGMENT5,
    
        aca.STATUS_LOOKUP_CODE AS STATUS_LOOKUP_CODE,
    
        aca.CLEARED_AMOUNT AS CLEARED_AMOUNT,
    
        aca.CURRENCY_CODE AS CURRENCY_CODE,
    
        aca.CLEARED_DATE AS CLEARED_DATE,
    
        aia.invoice_num AS INVOICE_NUM,
    
        aia.invoice_id AS INVOICE_ID,
    
        aipa.amount AS "AIPA.AMOUNT",
    
        idp.CALLING_APP_DOC_UNIQUE_REF2 AS CALLING_APP_DOC_UNIQUE_REF2,
    
      ipa.ext_bank_number AS EXT_BANK_NUMBER,
    
      ipa.ext_branch_number AS EXT_BRANCH_NUMBER,
    
      ipa.ext_bank_account_number AS EXT_BANK_ACCOUNT_NUMBER,
    
      ipa.ext_bank_account_iban_number
 AS EXT_BANK_ACCOUNT_IBAN_NUMBER
FROM ap_checks_all aca
       , ap_invoice_payments_all aipa
       , ap_invoices_all aia
       , ap_suppliers asa
       , hr_all_organization_units hr
       --
       , IBY_PAYMENTS_ALL ipa
       , IBY_DOCS_PAYABLE_ALL idp
       ,gl_code_combinations gcc
  WHERE     
    asa.vendor_id = aca.vendor_id
    and aipa.check_id = aca.check_id
    AND aia.invoice_id = aipa.invoice_id
     AND aca.checkrun_name LIKE '%TIERSEXVIR%' -- Campagne tiers
    AND aca.creation_date >= sysdate -0.75
    AND aca.STATUS_LOOKUP_CODE = 'NEGOTIABLE'
    AND aca.STATUS_LOOKUP_CODE != 'VOIDED'
    and aca.payment_type_flag ='A'
    and aca.org_id = hr.organization_id
    AND ipa.payment_process_request_name = aca.checkrun_name
    and aia.accts_pay_code_combination_id = gcc.code_combination_id
    and gcc.segment1 = '0597' /* FILTRE SOCIETE 0597 */
    AND idp.PAYMENT_ID = ipa.PAYMENT_ID
    AND idp.CALLING_APP_ID = 200
     -- and aca.check_id ='620795'
    AND idp.CALLING_APP_DOC_UNIQUE_REF2 = aia.invoice_id