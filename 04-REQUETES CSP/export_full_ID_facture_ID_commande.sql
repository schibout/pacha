select invoice_id, pha.po_header_id ID_commande , aia.attribute13 commande_XEROX  from ap_invoices_all aia, po_headers_all pha
where aia.attribute13 = pha.segment1 
and aia.org_id = pha.org_id
