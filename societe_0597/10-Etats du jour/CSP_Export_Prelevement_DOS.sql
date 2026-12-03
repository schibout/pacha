    select CREATION_DATE AS CREATION_DATE,
    JE_HEADER_ID AS JE_HEADER_ID,
    SHORT_NAME AS SHORT_NAME,
    NAME AS NAME,
    PÉRIODE AS PÉRIODE,
    STATUS AS STATUS,
    JE_SOURCE AS JE_SOURCE,
    JE_CATEGORY AS JE_CATEGORY,
    CATÉGORIE AS CATÉGORIE,
    FOLIO AS FOLIO,
    NOM_PIÈCE AS NOM_PIÈCE,
    NUMÉRO_PIÈCE AS NUMÉRO_PIÈCE,
    NUMÉRO_LIGNE AS NUMÉRO_LIGNE,
    MATRICULE_USER AS MATRICULE_USER,
    NOM_MATRICULE AS NOM_MATRICULE,
    SEGMENT1 AS SEGMENT1,
    SEGMENT2 AS SEGMENT2,
    SEGMENT3 AS SEGMENT3,
    SEGMENT4 AS SEGMENT4,
    SEGMENT5 AS SEGMENT5,
    SEGMENT6 AS SEGMENT6,
    SEGMENT7 AS SEGMENT7,
    SEGMENT8 AS SEGMENT8,
    SEGMENT9 AS SEGMENT9,
    LIBELLÉ_CPTE_LOCAL AS LIBELLÉ_CPTE_LOCAL,
    DESCRIPTION_LIGNE AS DESCRIPTION_LIGNE,
    DÉBIT AS DÉBIT,
    CRÉDIT AS CRÉDIT,
    DATE_COMPTABLE AS DATE_COMPTABLE,
    TYPE_EVT AS TYPE_EVT,
    TYPE_DEPENSES AS TYPE_DEPENSES,
    QTE AS QTE,
    ID_PROJET AS ID_PROJET,
    ID_TACHE AS ID_TACHE,
    TRANSFERE_PA AS TRANSFERE_PA,
    STATUT_LETTRAGE AS STATUT_LETTRAGE,
    DATE_LETTRAGE AS DATE_LETTRAGE,
    REFERENCE_LETTRAGE AS REFERENCE_LETTRAGE,
    CODE_PROJET AS CODE_PROJET,
    NOM_PROJET AS NOM_PROJET,
    CODE_TACHE
 AS CODE_TACHE
from (select T1.*,  ppa.segment1 as Code_projet  , ppa.name as Nom_Projet , pt.task_number as Code_Tache
  from (select
          to_char(gjh.creation_date, 'DD/MM/YYYY HH24:MI:SS') creation_date,
          gjh.je_header_id, --- ID GL
          gl.short_name,
          gl.name,
          gjh.period_name as Période,
          gjh.status,
          gjh.je_source,
          gjh.je_category,
          jecat.user_je_category_name as Catégorie,
          gjl.attribute9 as Folio,
          gjh.name as Nom_pièce,
          gjh.doc_sequence_value as Numéro_pièce,
          gjl.je_line_num as Numéro_ligne,
          fu.user_name as Matricule_user,
          fu.description as Nom_matricule,
          gcc.segment1,
          gcc.segment2,
          gcc.segment3,
          gcc.segment4,
          gcc.segment5,
          gcc.segment6,
          gcc.segment7,
          gcc.segment8,
          gcc.segment9,
          ffvt.description as Libellé_Cpte_Local,
          gjl.description as Description_Ligne,
          gjl.entered_dr as Débit,
          gjl.entered_cr as Crédit,
          to_char(gjh.default_effective_date, 'DD/MM/YYYY') as Date_comptable,
          gjl.attribute12 as TYPE_EVT, -- Si origine GL Type d'évenements
         gjl.attribute13 as TYPE_DEPENSES, -- Si origine GL Type de dépenses
         gjl.attribute14 as QTE, -- Si originie GL Qté
           gjl.attribute11 as ID_PROJET,
        gjl.attribute17 as ID_TACHE,
      gjl.attribute16 as TRANSFERE_PA,
      grl.jgzz_recon_status STATUT_LETTRAGE,
      grl.jgzz_recon_date DATE_lETTRAGE,
      grl.jgzz_recon_ref REFERENCE_LETTRAGE
          from gl_je_headers        gjh,
               gl_je_lines          gjl,
               gl_code_combinations gcc,
               fnd_user             fu,
               gl_je_categories_vl  jecat,
               fnd_flex_value_sets  ffvs,
               fnd_flex_values_vl   ffv,
               fnd_flex_values_tl   ffvt,
               gl_ledgers           gl,
               gl_je_lines_recon grl
         where gjl.je_header_id = gjh.je_header_id
           and gjl.code_combination_id = gcc.code_combination_id
           and gjh.created_by = fu.user_id
           and gjh.je_category = jecat.je_category_name
           and gjh.ledger_id = gl.ledger_id
           and gl.ledger_category_code = 'PRIMARY'
           and flex_value_set_name = 'DAOPCCF_LOCAL'
           AND ffvs.flex_value_set_id = ffv.FLEX_VALUE_SET_ID
           and ffv.flex_value_id = ffvt.flex_value_id
           and ffvt.language = 'F'
           and gcc.segment3 = ffvt.flex_value_meaning
           and gcc.segment2 ='DOS'
           and gcc.segment3 ='585000'
           and gcc.segment1 = '0597' /* FILTRE SOCIETE 0597 */
    and gjh.je_header_id = grl.je_header_id
    and gjl.je_line_num = grl.je_line_num
    and  grl.jgzz_recon_status <> 'R'
           and gjh.creation_date >=to_date('29/06/2024 10:45:00', 'DD/MM/YYYY HH24:MI:SS')) t1   ----- Indiquer ici la date du premier jour M+1
  left outer join pa_projects_all ppa
    on to_char(ppa.project_id) = T1.ID_PROJET
  left outer join pa_tasks pt
    on to_char(pt.task_id) = T1.ID_TACHE
order by 2, 12, 13)