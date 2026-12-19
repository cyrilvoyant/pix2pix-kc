% lancer : calcule le rapport, puis propose de l'ouvrir une fois fini.
f = publish('pix2pix.m', 'outputDir', pwd);
if strcmp(questdlg('Rapport prêt.', 'pix2pix', 'Ouvrir', 'Fermer', 'Ouvrir'), 'Ouvrir')
    web(f, '-browser');
end
