# -*- coding: utf-8 -*-
"""Doublure de la bibliothèque RPA `gmail` : les mails sont écrits dans FAUX_DRIVE/mails.jsonl."""
import json
import os
from pathlib import Path


class Mail:
    def _noter(self, **mail):
        with (Path(os.environ["FAUX_DRIVE"]) / "mails.jsonl").open("a", encoding="utf-8") as f:
            f.write(json.dumps(mail, ensure_ascii=False, default=str) + "\n")

    def demarrageRobot(self, nomRobot):
        self._noter(type="demarrage", robot=nomRobot)

    def finRobot(self, nomRobot):
        self._noter(type="fin", robot=nomRobot)

    def sendMail(self, msgTo, subject, body, msgToCC=None):
        self._noter(type="mail", to=msgTo, cc=msgToCC, objet=subject, corps=body)

    def ErreurRobot(self, nomRobot=None, subjectMail=None, msgTo=None, msgError=None):
        self._noter(type="erreur_robot", robot=nomRobot, objet=subjectMail, to=msgTo, corps=msgError)
