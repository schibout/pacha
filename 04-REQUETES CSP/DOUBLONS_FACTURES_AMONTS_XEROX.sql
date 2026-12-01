select houa.name, asp.segment1  Numero_fournisseur, asp.vendor_name Nom_fournisseur, t1.invoice_num, t1.invoice_date, t1.invoice_amount, t1.amount_paid Montant_payé, T1.creation_date, T1.source from (
select *   from ap_invoices_all aia where EXISTS (
select 'X' from ap_invoices_all b where  b.invoice_num = substr(aia.invoice_num, -6) and b.invoice_amount = aia.invoice_amount and aia.vendor_id = b.vendor_id and b.source <> aia.source and aia.invoice_type_lookup_code = b.invoice_type_lookup_code )
UNION
select * from ap_invoices_all aia where EXISTS (
select 'X' from ap_invoices_all b where  aia.invoice_num = substr(b.invoice_num, -6) and b.invoice_amount = aia.invoice_amount and aia.vendor_id = b.vendor_id and b.source <> aia.source and aia.invoice_type_lookup_code = b.invoice_type_lookup_code )
) t1
join hr_all_organization_units houa on houa.organization_id = t1.org_id
join ap_suppliers asp on asp.vendor_id = t1.vendor_id
where T1.creation_date > TO_DATE ('01/01/2024 00:00:00', 'DD/MM/YYYY HH24:MI:SS')

order by substr(t1.invoice_num, -6)