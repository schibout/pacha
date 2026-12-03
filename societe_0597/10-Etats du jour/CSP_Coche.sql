    Select distinct a.invoice_id AS INVOICE_ID,
    
                a.org_id AS ORG_ID,
    
                a.pay_group_lookup_code AS PAY_GROUP_LOOKUP_CODE,
    
                a.INVOICE_TYPE_LOOKUP_CODE AS INVOICE_TYPE_LOOKUP_CODE,
    
                hr.name AS NAME,
    
                gcc.concatenated_segments AS CONCATENATED_SEGMENTS,
    
                gcc.segment1 AS SEGMENT1,
    
                gcc.segment2 AS SEGMENT2,
    
                gcc.segment3 AS SEGMENT3,
    
                gcc.segment4 AS SEGMENT4,
    
                gcc.segment5 AS SEGMENT5,
    
                c.vendor_name AS VENDOR_NAME,
    
                c.segment1 AS SEGMENT1_1,
    
                assa.vendor_site_code AS VENDOR_SITE_CODE,
    
                assa.VENDOR_SITE_ID AS VENDOR_SITE_ID,
    
                a.invoice_num AS INVOICE_NUM,
    
                a.doc_sequence_value AS DOC_SEQUENCE_VALUE,
    
                a.invoice_currency_code AS INVOICE_CURRENCY_CODE,
    
                to_char(a.invoice_date, 'DD/MM/YYYY') AS INVOICE_DATE,
    
                to_char(b.due_date, 'DD/MM/YYYY') AS DUE_DATE,
    
                b.iby_hold_reason AS IBY_HOLD_REASON,
    
                sum(b.amount_remaining) AS "SUM(B.AMOUNT_REMAINING)",
    
                a.attribute3 AS ATTRIBUTE3,
    
                ieba.iban AS IBAN_SCHEDULE,
    
                b.payment_method_code AS PAYMENT_METHOD_CODE,
    
                apt.name

 AS NAME_1
FROM AP_INVOICES_ALL            a,
       AP.AP_PAYMENT_SCHEDULES_ALL   b,
       ap.ap_suppliers               c,
       ap.ap_supplier_sites_all      assa,
       HR.HR_ALL_ORGANIZATION_UNITS  hr,
       APPS.gl_code_combinations_kfv gcc,
       iby_ext_bank_accounts         ieba,
       ap_terms                      apt
 WHERE 1 = 1

   and a.terms_id = apt.term_id
   and a.INVOICE_ID = b.INVOICE_ID
   and b.AMOUNT_REMAINING <> 0
   and a.vendor_id = c.vendor_id
   AND a.vendor_id = assa.vendor_id
   and a.vendor_site_id = assa.VENDOR_SITE_ID
   and a.org_id = hr.organization_id
   and a.accts_pay_code_combination_id = gcc.code_combination_id
   and gcc.segment1 = '0597' /* FILTRE SOCIETE 0597 */
   AND b.external_bank_account_id = ieba.ext_bank_account_id(+)
   AND b.hold_flag = 'Y'
 group by a.invoice_id,
          a.org_id,
          a.pay_group_lookup_code,
          hr.name,
          gcc.segment1,
          gcc.segment2,
          gcc.segment3,
          gcc.segment4,
          gcc.segment5,
          c.vendor_name,
          c.segment1,
          a.invoice_num,
          a.doc_sequence_value,
          a.invoice_currency_code,
          gcc.concatenated_segments,
          a.payment_currency_code,
          a.invoice_date,
          b.due_date,
          b.iby_hold_reason,
          a.INVOICE_TYPE_LOOKUP_CODE,
          a.attribute3,
          ieba.iban,
          apt.name,
          b.payment_method_code,
          assa.vendor_site_code,
          assa.VENDOR_SITE_ID
