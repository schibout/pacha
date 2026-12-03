select houa.name,
 aia.creation_date,
 aia.invoice_id,
 aia.invoice_num,
 aia.source,
 aia.attribute9,
 aia.payment_method_code,
 aia.invoice_date,
 aia.invoice_amount,
 ffvv.attribute16 from ap_invoices_all aia,  gl_ledgers gl,
 fnd_flex_value_sets ffvs,
       fnd_flex_values ffvv,
       fnd_flex_values_tl ffvt ,
       hr_all_organization_units houa
       where  aia.set_of_books_id = gl.ledger_id
     and ffvs.flex_value_set_id = ffvv.flex_value_set_id
   and ffvs.flex_value_set_name = 'DAOPCCF_STE'
   and ffvt.flex_value_id = ffvv.flex_value_id
   and ffvv.flex_value like '0%'
   and ffvt.language = 'F'
   and gl.short_name = ffvv.flex_value
   and houa.organization_id = aia.org_id
   and  source not in  ('SURTAXE') and
NOT EXISTS (select '1'
                           from fnd_attached_documents fad,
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
                            and fad.pk1_value = to_char(aia.invoice_id))
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = aia.invoice_id and aha.release_lookup_code is null)          
and NOT EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = aia.invoice_id and aha.hold_lookup_code like 'En litige%')
order by aia.attribute9, houa.name
