select houa.name,
 aia.invoice_id,
 aia.invoice_num,
 aia.invoice_date,
 aia.invoice_amount,
  ffvv.attribute16 from ap_invoices_all aia, gl_ledgers gl,
 fnd_flex_value_sets ffvs,
       fnd_flex_values ffvv,
       fnd_flex_values_tl ffvt ,
       hr_all_organization_units houa
       where amount_paid = invoice_amount
and aia.cancelled_date is  null
and aia.set_of_books_id = gl.ledger_id
and invoice_amount <> 0
and ffvs.flex_value_set_id = ffvv.flex_value_set_id
   and ffvs.flex_value_set_name = 'DAOPCCF_STE'
   and ffvt.flex_value_id = ffvv.flex_value_id
   and ffvv.flex_value like '0%'
   and ffvt.language = 'F'
   and gl.short_name = ffvv.flex_value
   and houa.organization_id = aia.org_id

and EXISTS (select 'X' from ap_holds_all aha where aia.invoice_id = aha.invoice_id
and aha.release_lookup_code is null)
