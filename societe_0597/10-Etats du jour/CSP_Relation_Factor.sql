    select ap1.vendor_name AS FOURNISSEUR,
    
       ap1.segment1 AS "NUM FOURNISSEUR",
    
       apsa1.vendor_site_code AS "SITE FOURNISSEUR",
    
       hr1.name AS UO,
    
       ap2.vendor_name AS FACTOR,
    
       ap2.segment1 AS "NUM FACTOR",
    
       APSA2.VENDOR_SITE_ID AS VENDOR_SITE_ID,
    
       apsa2.pay_site_flag AS SITE_REGLEMENT,
    
       ap1.attribute3 AS FOURNISSEURS_COMBUSTIBLES,
    
       ap1.attribute8 AS CLASSIFICATION_ACHATS,
    
       apsa2.vendor_site_code AS "SITE FACTOR",
    
       to_char(iepr.from_date, 'DD/MM/YYYY') AS "DEB RELATION",
    
       to_char(iepr.to_date, 'DD/MM/YYYY') AS "FIN RELATION",
    
       ieba.iban
 AS "IDAN FACTOR"
from IBY_EXT_PAYEE_RELATIONSHIPS iepr,
       ap_suppliers                ap1,
       ap_supplier_sites_all       apsa1,
       hr_all_organization_units   hr1,
       ap_suppliers                ap2,
       ap_supplier_sites_all       apsa2,
       iby_external_payees_all     payee,
       iby_pmt_instr_uses_all      a2,
       iby_ext_bank_accounts       ieba
 where ap1.party_id = iepr.party_id
   and apsa1.vendor_id = ap1.vendor_id
   and apsa1.vendor_site_id = iepr.supplier_site_id
   and hr1.organization_id = apsa1.org_id
   and ap2.party_id = iepr.remit_party_id
   and apsa2.vendor_id = ap2.vendor_id
   and apsa2.vendor_site_id = iepr.remit_supplier_site_id
   and payee.supplier_site_id = apsa2.vendor_site_id
   and a2.ext_pmt_party_id(+) = payee.ext_payee_id
   and a2.instrument_id = ieba.ext_bank_account_id(+)
   and iepr.active = 'Y'
   and exists (select 1 from gl_code_combinations gcc0597 where gcc0597.code_combination_id = apsa1.accts_pay_code_combination_id and gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
