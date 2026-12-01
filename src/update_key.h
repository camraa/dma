// update_key.h - clé PUBLIQUE de signature des mises à jour (ECDSA P-256 : X puis Y, 128 caractères hexadécimaux).
// Vide : version.json n'est pas signé (fonctionnement d'avant 1.4.3).
// Remplie : l'application et le lanceur refusent toute mise à jour dont version.json n'est pas signé par la clé
// privée de l'éditeur, qui reste sur son PC (tools\signature.ps1). Créée par : tools\signature.ps1 -NouvelleCle
#pragma once
#define UPDATE_PUBKEY ""
