# -*- coding: utf-8 -*-
"""
Doublure de la bibliothèque RPA `gdrive` pour les tests : le « Drive » est un
dossier local donné par la variable d'environnement FAUX_DRIVE. Un identifiant
de dossier Drive est un sous-dossier, un identifiant de fichier est
« dossier/nom ».
"""
import json
import os
import shutil
from pathlib import Path

import pandas as pd


def _racine():
    return Path(os.environ["FAUX_DRIVE"])


def _journal(evenement):
    with (_racine() / "journal.jsonl").open("a", encoding="utf-8") as f:
        f.write(json.dumps(evenement, ensure_ascii=False, default=str) + "\n")


class _Requete:
    def __init__(self, evenement, reponse):
        self.evenement, self.reponse = evenement, reponse

    def execute(self):
        _journal(self.evenement)
        return self.reponse


class _Service:
    def spreadsheets(self):
        return self

    def values(self):
        return self

    def append(self, **kw):
        return _Requete({"type": "append", **kw}, {"updates": {"updatedRange": "'HistoExec'!A42:F42"}})

    def batchUpdate(self, **kw):
        return _Requete({"type": "batchUpdate", **kw}, {})


class gdrive:
    def __init__(self, dossier_id, token=None):
        self.dossier_id = dossier_id
        self.token = token

    def getRootFolderId(self):
        return self.dossier_id

    def get_Element_id(self, nom):
        if not (_racine() / self.dossier_id / nom).is_file():
            raise FileNotFoundError(nom)
        return f"{self.dossier_id}/{nom}"

    def download_fileById(self, file_id, folder_path=None):
        # Concaténation volontaire : la vraie bibliothèque attend un dossier terminé par un séparateur.
        shutil.copy(_racine() / file_id, folder_path + Path(file_id).name)

    def get_childrenFolder(self, dossier_id, filesOnly=True):
        return [
            {"id": f"{dossier_id}/{f.name}", "name": f.name, "mimeType": "fichier"}
            for f in sorted((_racine() / dossier_id).iterdir()) if f.is_file()
        ]

    def downloadDocuments(self, ids, noms, dossier):
        for file_id, nom in zip(ids, noms):
            shutil.copy(_racine() / file_id, dossier + nom)

    def uploadFileToDrive(self, chemin, nom=None, folder_id=None, override=False):
        compteur = _racine() / "echecs_upload.txt"
        if compteur.is_file():
            restant = int(compteur.read_text() or 0)
            if restant > 0:
                compteur.write_text(str(restant - 1))
                raise ConnectionError("Echec d'upload simulé")
        cible = _racine() / (folder_id or self.dossier_id)
        cible.mkdir(parents=True, exist_ok=True)
        shutil.copy(chemin, cible / (nom or os.path.basename(chemin)))
        _journal({"type": "upload", "dossier": folder_id or self.dossier_id, "nom": nom or os.path.basename(chemin)})

    def exportGsheetToDataFrame(self, spreadsheet_id, onglet):
        return pd.read_csv(_racine() / f"{spreadsheet_id}_{onglet}.csv", sep=";", dtype=str, keep_default_na=False)

    SetValuesGsheetToDataFrame = exportGsheetToDataFrame

    def get_SheetColumnCount(self, spreadsheet_id, onglet):
        return 6

    def get_SheetId(self, spreadsheet_id, onglet):
        return 123

    def getGheetService(self):
        return _Service()
