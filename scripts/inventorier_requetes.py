"""Inventaire local, sans execution SQL. Dependance : openpyxl."""
import csv
import json
import unicodedata
from collections import Counter
from datetime import date, datetime
from pathlib import Path

import openpyxl

ROOT = Path(__file__).resolve().parents[1]


def norm(value):
    return ''.join(c for c in unicodedata.normalize('NFD', str(value or ''))
                   if not unicodedata.combining(c)).strip().lower()


def value(v):
    return v.isoformat() if isinstance(v, (date, datetime)) else ('' if v is None else v)


def write_csv(name, rows):
    with (ROOT / name).open('w', encoding='utf-8-sig', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]), delimiter=';')
        writer.writeheader()
        writer.writerows(rows)


def main():
    central = openpyxl.load_workbook(ROOT / 'OrdonnanceurCentral.xlsx', read_only=True, data_only=True)
    sheet = central['Feuil1']
    it = iter(sheet.values)
    headers = next(it)
    projects = [dict(zip(headers, map(value, r))) for r in it if r and r[0] is not None]
    write_csv('inventaire_ordonnanceur.csv', projects)
    # Association semantique : les identifiants Drive ne sont pas presents dans les dossiers locaux.
    inferred = {'04-REQUETES CSP': 6, '07-Fermeture Commandes automatique': 20, '10-Etats du jour': 37}
    records, summary = [], []
    for path in sorted(ROOT.rglob('*.xlsx')):
        # '~$...' : fichier verrou créé par Excel quand un classeur est ouvert, illisible.
        if path.name == 'OrdonnanceurCentral.xlsx' or path.name.startswith('~$'):
            continue
        wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        for sheet in wb:
            it = iter(sheet.values)
            headers = next(it, ())
            nh = [norm(h) for h in headers]
            if 'nom requete' not in nh or 'execution' not in nh:
                continue
            counts = Counter()
            for line, row in enumerate(it, 2):
                data = dict(zip(nh, map(value, row)))
                if not data.get('nom requete'):
                    continue
                flag = norm(data.get('execution'))
                counts[flag] += 1
                if flag != 'oui':
                    continue
                sql = path.parent / str(data['nom requete'])
                matches = [p for p in projects if p['filenameLanceur'] == path.name]
                if path.parent.name in inferred:
                    matches = [p for p in matches if p['IdExec'] == inferred[path.parent.name]]
                    relation = 'probable : nom du dossier et domaine metier'
                else:
                    relation = 'probable : nom de lanceur unique'
                project = matches[0] if len(matches) == 1 else {}
                raw = sql.read_bytes() if sql.exists() else b''
                try:
                    text = raw.decode('utf-8-sig')
                    encoding = 'utf-8' if raw else ''
                except UnicodeDecodeError:
                    text = raw.decode('cp1252')
                    encoding = 'cp1252'
                records.append({
                    'dossier': path.parent.relative_to(ROOT).as_posix(),
                    'classeur': path.relative_to(ROOT).as_posix(), 'onglet': sheet.title,
                    'ligne_excel': line, 'nom_requete': data['nom requete'],
                    'execution_requete': data['execution'], 'type_requete': data.get('type requete', ''),
                    'description': data.get('description requete', ''), 'parametres': data.get('parametres', ''),
                    'date_expiration_requete': data.get('date expiration requete', ''),
                    'nom_fichier_sortie': data.get('nom fichier sortie', ''),
                    'format_horodatage': data.get('formathorodatage', ''),
                    'format_fichier_sortie': data.get('fomat fichier sortie', ''),
                    'repertoire_sortie_local_declare': data.get('repertoire fichier sortie', ''),
                    'frequence_requete': data.get('frequence execution', ''),
                    'mode_execution': data.get('mode execution', ''), 'condition_execution': data.get('condition exection', ''),
                    'id_projet_probable': project.get('IdExec', ''),
                    'projet_probable': project.get('ProjectName', ''), 'rattachement': relation,
                    'execution_projet': project.get('Exécution', ''),
                    'drive_entree_id_probable': project.get('DownloadDossier_drive_id', ''),
                    'drive_sortie_id_probable': project.get('UploadDossier_drive_id', ''),
                    'programmation_commentaire': project.get('commentaires', ''),
                    'chemin_sql': sql.relative_to(ROOT).as_posix(),
                    'sql_present': 'oui' if sql.exists() else 'non', 'encodage_sql': encoding,
                    'contenu_sql': text,
                })
            summary.append({'classeur': path.relative_to(ROOT).as_posix(), 'oui': counts['oui'], 'non': counts['non'], 'autres': sum(v for k,v in counts.items() if k not in ('oui','non'))})
        wb.close()
    write_csv('requetes_actives.csv', records)
    write_csv('synthese_classeurs.csv', summary)
    assert all(norm(r['execution_requete']) == 'oui' for r in records)
    assert len(records) == sum(r['oui'] for r in summary)
    with (ROOT / 'requetes_actives.csv').open(encoding='utf-8-sig', newline='') as f:
        assert list(csv.DictReader(f, delimiter=';')) == [{k: str(v) for k,v in r.items()} for r in records]
    print(json.dumps({'projets': len(projects), 'projets_oui': sum(norm(p.get('Exécution')) == 'oui' for p in projects),
                      'requetes_oui': len(records), 'sql_distincts': len({r['chemin_sql'] for r in records}),
                      'sql_manquants': sum(r['sql_present'] == 'non' for r in records), 'classeurs': summary}, ensure_ascii=False, indent=2))
    central.close()


if __name__ == '__main__':
    main()
