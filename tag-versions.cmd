@echo off
REM Creates the version tags on GitHub. Run once from this folder (needs Git for Windows):
REM   double-click this file, or run it in a terminal inside the Commit-Game folder.
git fetch origin
git tag -a v0.1 5f843a7 -m "v0.1: first playable prototype"
git tag -a v0.2 0e9fc6f -m "v0.2: interactive look"
git tag -a v0.3 7957614 -m "v0.3: cartoon characters"
git tag -a v0.4 c60bbd1 -m "v0.4: adventure mode"
git tag -a v0.5 479277b -m "v0.5: player customization"
git tag -a v0.6 6ab5c8a -m "v0.6: real art, sound, career counsellor"
git tag -a v0.7 d0ced6d -m "v0.7: daily life on a map of Pune"
git tag -a v0.8 5d0cc7a -m "v0.8: career guide and 5-year planning call"
git tag -a v0.9 21a6775 -m "v0.9: sounds and the first Windows build"
git tag -a v1.0 fa5549b -m "v1.0: walkable top-down Pune neighbourhood"
git tag -a v2.0-preview 20001c5 -m "v2.0-preview: 3D street corner"
git tag -a v2.1-preview a8180b6 -m "v2.1-preview: colourful KayKit 3D city"
git tag -a v2.2-preview 3933601 -m "v2.2-preview: questions asked in the city"
git tag -a v2.3-preview d3ef295 -m "v2.3-preview: a living day in the 3D city"
git tag -a v2.4-preview 51b22b5 -m "v2.4-preview: Money app on your phone"
git tag -a v2.5-preview a9da133 -m "v2.5-preview: working abroad as an NRI"
git tag -a v2.5.1 cb5b226 -m "v2.5.1: no more overlapping text"
git push origin --tags
pause
