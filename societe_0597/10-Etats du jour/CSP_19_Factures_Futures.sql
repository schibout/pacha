    SELECT houa.name AS UO,
    
aia.invoice_num AS NUMERO_FACTURE,
    
aia.invoice_amount AS MONTANT_TTC,
    
aia.invoice_date AS DATE_FACTURE,
    
asp.vendor_name AS NOM_FOURNISSEUR,
    
asp.segment1 AS NUMERO_FOURNISSEUR,
    
apsa.vendor_site_code
 AS SITE_FOURNISSEUR
from ap_invoices_all aia,
ap_suppliers asp,
ap_supplier_sites_all apsa,
hr_all_organization_units houa
where invoice_date >= add_months(trunc(sysdate, 'mm'), 1) and cancelled_by is null and nvl(amount_paid,0) =0
and aia.vendor_id = asp.vendor_id
and aia.vendor_site_id = apsa.vendor_site_id
and asp.vendor_id = apsa.vendor_id
and aia.org_id = houa.organization_id
and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */