select distinct aia.creation_date,
 aia.invoice_num,
 pv.segment1,
 pv.vendor_name,
 pvs.vendor_site_code,
 pha.segment1 "N° de commande",
 aia.invoice_id
-- , aila.line_number, aila.description, pha.segment1 --, pvs.attribute4, pvs.vendor_site_id
from  ap_invoices_all         aia
      , po_vendors            pv
      , po_vendor_sites_all   pvs
      , ap_invoice_lines_all  aila
      , po_headers_all         pha
where --aia.invoice_num = 'GE00482304078'
      --and 
      pv.vendor_id = aia.vendor_id
      and pvs.vendor_site_id = aia.vendor_site_id
      and aila.invoice_id = aia.invoice_id
      and aila.line_type_lookup_code = 'ITEM'
      and pha.po_header_id = aila.po_header_id
      and pvs.attribute4 IS NULL -- sans site iValua
      and pha.segment1 like 'BC%' -- Rapproché d'une commande DSP
      and EXISTS ( -- avec des blocages ouverts
                  select  *
                  from    ap_holds_all
                  where   invoice_id = aia.invoice_id
                          --AND (release_lookup_code <> 'APPROVED' AND (status_flag IS NULL OR status_flag <> 'R'))
                          AND release_reason IS NULL
      )
ORDER BY aia.creation_date DESC