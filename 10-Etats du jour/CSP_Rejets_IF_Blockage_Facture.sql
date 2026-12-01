    SELECT 
  aia.invoice_num AS NUM_FACT,
    
  TRANSLATE(
    REPLACE(REPLACE(REPLACE(REPLACE(
      didi.hold_code,
      'Ã©', 'e'),
      'Ã¿', 'e'),
      'Ã×', 'e'),
      'Ã', 'A'
    ),
    'ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜאגהחיטךכמןפצשûüÿ',
    'AAACEEEEIIOOUUUaaaceeeeii oouuuy'
  ) AS HOLD_CODE,
    
  TRANSLATE(
    REPLACE(REPLACE(REPLACE(REPLACE(
      dpm.message_text,
      'Ã©', 'e'),
      'Ã¿', 'e'),
      'Ã×', 'e'),
      'Ã', 'A'
    ),
    'ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜאגהחיטךכמןפצשûüÿ',
    'AAACEEEEIIOOUUUaaaceeeeii oouuuy'
  ) 
 AS MOTIF
FROM 
  APPS.dka_iapfac_debloc_interface didi, 
  dka_program_messages dpm, 
  ap_invoices_all aia
WHERE 
  to_char(didi.record_id) = to_char(dpm.table_id)
  AND didi.invoice_id = aia.invoice_id
  AND dpm.table_name = 'DKA_IAPFAC_DEBLOC_INTERFACE'