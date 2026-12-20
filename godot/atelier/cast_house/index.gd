extends RefCounted
# Generat din pachetele aprobate.
const ROLES := {
  "achim": {"story": {"after": ["Achim agață cârligul în gaica roasă. Așază spița cu semnul în sus și se dă într-o parte ca să încapă încă un om.", "Achim ține gaica goală. Întinde cârligul cu mânerul înainte, apoi caută cu palma liberă locul unde să sprijine roata."], "title": "Cârligul și gaica roasă"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/achim_7d6894f3df25b50dad5e.glb", "torso": "res://atelier/cast_house/generated/achim_de666b403a0808b50c3c.glb"}
  }},
  "ana": {"story": {"after": ["Ana coboară fluierul după două sunete. Netezește capătul verde al firului și îți întoarce, din gură, sunetul lung.", "Ana vâră capătul verde sub nod și mai cântă o dată sfârșitul, încet. Fluierul rămâne la piept; nu se mai uită după oi."]}, "visual": {
    "vale": {"elbow_l": "res://atelier/cast_house/generated/ana_d6e05e830d5f18d07437.glb", "elbow_r": "res://atelier/cast_house/generated/ana_d6e05e830d5f18d07437.glb", "head": "res://atelier/cast_house/generated/ana_c1536e7f7b24fdb7a4d5.glb", "hips": "res://atelier/cast_house/generated/ana_5cfd07f25def4901292a.glb", "torso": "res://atelier/cast_house/generated/ana_57a29d9c8d58bbec658e.glb", "upper_l": "res://atelier/cast_house/generated/ana_5f8510e01f222153ab08.glb", "upper_r": "res://atelier/cast_house/generated/ana_5f8510e01f222153ab08.glb"}
  }},
  "anica": {"story": {"after": ["Ștergarul cârpit trece de pe șorț peste farfuria deoparte. Până se strânge taraba, sub el rămâne bucata cu vișine din mijloc.", "Ștergarul cârpit stă desfăcut pe tejghea, sub bucățile de-o seamă. Când mai rămân două, Anica le lasă la vedere până strânge taraba."], "title": "Ștergarul cu două rânduri de cârpeli"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/anica_f750db72e02ff6b4e367.glb", "elbow_r": "res://atelier/cast_house/generated/anica_e4cc4cc21856f5170953.glb", "head": "res://atelier/cast_house/generated/anica_f5d62233c092e60074df.glb", "hips": "res://atelier/cast_house/generated/anica_4fc3631edcf273988d3c.glb"}
  }},
  "apa": {"story": {"after": ["Dâra de spumă se rupe lângă muchia uscată. Sub piatră se aude apa. Când te întorci, frântura albă îți arată unde să asculți.", "Dinspre mal se vede o fâșie netedă între cele două dâre. Glasul îți lasă timp să tragi aer. Pe mal rămâne loc și pentru următorul om."], "title": "Piatra albă dintre doi curenți"}, "visual": {
    "trace": {"ground": "res://atelier/cast_house/generated/apa_dca439491710198f9a44.glb"}
  }},
  "clopotar_vale": {"story": {"after": ["Își netezește petecul și se așază la capătul laviței. Își lasă palma pe lemn, gata să prindă bătaia când va trage altcineva.", "La marginea horei își ridică tivul căciulii cu degetul prins sub petec. Ține călcâiul nemișcat până se opresc și ceilalți."], "title": "Petec de pâslă, cu un colț întors"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/clopotar_vale_29f4b9b856813d7c4b72.glb", "torso": "res://atelier/cast_house/generated/clopotar_vale_1f70de0d9b8629dd3ae9.glb"}
  }},
  "costea": {"story": {"after": ["Cu banul pe scândură, Costea ridică ochii către omul care vorbește. Degetul i se oprește la cusătura buzunarului gol.", "Costea strânge pânza peste dintele lipsă și o îndeasă sub tiv. La următoarea vorbă, degetul caută muchia și găsește doar pânza."], "title": "Banul cu muchia tocită"}, "visual": {
    "beyond": {"torso": "res://atelier/cast_house/generated/costea_6d513725dd36b844593a.glb"},
    "copper": {"head": "res://atelier/cast_house/generated/costea_8709ee9e8f7c4a44039d.glb", "torso": "res://atelier/cast_house/generated/costea_ea29e8dc4e1f3c0719ff.glb"},
    "court": {"head": "res://atelier/cast_house/generated/costea_5e508a78296f5589e587.glb", "torso": "res://atelier/cast_house/generated/costea_6fe4295c79139ccd90b5.glb"},
    "folk": {"head": "res://atelier/cast_house/generated/costea_40ca8079f492fd5154ba.glb"},
    "glass": {"torso": "res://atelier/cast_house/generated/costea_46e0e9abdc49aac29912.glb"},
    "vale": {"torso": "res://atelier/cast_house/generated/costea_e270f60b091d2cde1b80.glb"}
  }},
  "dinu": {"story": {"after": ["Pe treapta spartă rămâne o dungă de var. Dinu o prinde în lumină la schimb și își trece unghia peste a patra crestătură a mânerului vechi, prins la brâu.", "Dinu pipăie mânerul vechi, prins la brâu. Când îi vine rândul să dea el cheia, așază felinarul la mijloc și așteaptă să i se deschidă palma."], "title": "Mânerul vechi cu patru crestături"}, "visual": {
    "court": {"torso": "res://atelier/cast_house/generated/dinu_651211690214654dcd12.glb"},
    "folk": {"head": "res://atelier/cast_house/generated/dinu_b4e30b51f97f25484d37.glb"},
    "vale": {"torso": "res://atelier/cast_house/generated/dinu_e41a4e405dfc174799e2.glb"}
  }},
  "dobra": {"story": {"after": ["Din buzunarul șorțului atârnă un colț cu dungă cenușie. Un om de pe laviță îl trage singur și i-l pune Dobrei pe umărul care o doare.", "Dobra ține palma deschisă lângă vatră. Omul din patul de lângă ușă îi pune fașa în ea, cu dunga în sus. Ea își lasă umărul jos și nu mai strânge din dinți."], "title": "Fașa curată cu dunga cenușie, pe umărul ei"}, "visual": {
    "glass": {"elbow_l": "res://atelier/cast_house/generated/dobra_e7974ab20bd1d9fcb6d8.glb", "elbow_r": "res://atelier/cast_house/generated/dobra_e7974ab20bd1d9fcb6d8.glb", "head": "res://atelier/cast_house/generated/dobra_0429feaca1f44bc553e7.glb", "hips": "res://atelier/cast_house/generated/dobra_3dc86743bc90e0172938.glb", "torso": "res://atelier/cast_house/generated/dobra_3b8da10a4a36da371859.glb"}
  }},
  "dochia": {"story": {"after": ["Ghemul e iar în buzunar. La prag a rămas mostra brună, cu un nod la capăt: semnul vecinei care a comandat primul tiv.", "Dochia întoarce manșeta cu unghia. Pe dos, lângă cusătura veche, dunga prinde lumină o clipă; apoi își netezește mâneca la loc."], "title": "Ghemul arămiu din buzunarul șorțului"}, "visual": {
    "vale": {"elbow_l": "res://atelier/cast_house/generated/dochia_11f5ad8bc79e8a6f5a18.glb", "elbow_r": "res://atelier/cast_house/generated/dochia_52d68d37da7f95b92038.glb", "head": "res://atelier/cast_house/generated/dochia_a36dabed1df1c900eac7.glb", "hips": "res://atelier/cast_house/generated/dochia_2e348469d0ed184f9cb3.glb", "torso": "res://atelier/cast_house/generated/dochia_166de6936e8e97ea346f.glb"}
  }},
  "fartatul": {"story": {"after": ["Dalta rămâne între cele două crestături. La schimb, omul coboară plumbul lângă fiecare crestătură și vede singur cât s-a tras lemnul.", "La schimb, omul găsește crestătura scurtă dintr-o privire. Vârful daltei intră acolo, sub capătul care joacă, iar celălalt rămâne prins."], "title": "Firul cu plumb și lemnul care joacă"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/fartatul_bf7b636721e05b711d1a.glb", "torso": "res://atelier/cast_house/generated/fartatul_ceaff791b7de75ad39b8.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/fartatul_0809f5f63088d68d314c.glb"}
  }},
  "floarea": {"story": {"after": ["Cu ochii închiși, Floarea urmează tivul cu degetul până la nod. Lasă marginea pânzei la vedere.", "Floarea împăturește pânza, lăsând firul lung afară. Tudosia îl va putea apuca de capăt, fără să desfacă nodul."], "title": "Nodul de lângă tiv"}, "visual": {
    "beyond": {"elbow_l": "res://atelier/cast_house/generated/floarea_5292fddf3df0db52a204.glb", "elbow_r": "res://atelier/cast_house/generated/floarea_5292fddf3df0db52a204.glb", "head": "res://atelier/cast_house/generated/floarea_121b80f774bacea2d1d9.glb", "hips": "res://atelier/cast_house/generated/floarea_79e58ff9a84397f79f12.glb", "torso": "res://atelier/cast_house/generated/floarea_b3ee30b68aa3b15af554.glb"}
  }},
  "gavril": {"story": {"after": ["Gavril își trece degetul mare peste nodul gros de la capătul funiei prinse la brâu. Îl mai strânge o dată, să-l simtă și prin mănușă.", "Gavril întinde funia pe podeaua bolniței până la nodul mic. Locul lui de pe poliță încape între vatră și pragul ușii."], "title": "Nodul mare de apucat și nodul mic de măsură"}, "visual": {
    "glass": {"elbow_l": "res://atelier/cast_house/generated/gavril_e0bd4a32d533cf01e465.glb", "head": "res://atelier/cast_house/generated/gavril_f2076236758d73ac4750.glb", "torso": "res://atelier/cast_house/generated/gavril_f7e9412b45c3143ed77c.glb"}
  }},
  "grajdar": {"story": {"after": ["Acul stă din nou în mânecă. Sub cataramă, pe fața dinspre cal, se simte un singur punct de ață mai gros.", "Aceeași curea, fără semn la cataramă. Pe dosul urechii acului, o adâncitură cât un grăunte; degetul lui o caută fără să se uite."], "title": "Ac de ham trecut prin mânecă"}, "visual": {
    "trace": {"ground": "res://atelier/cast_house/generated/grajdar_5156eea7d7af021876c1.glb"},
    "vale": {"elbow_l": "res://atelier/cast_house/generated/grajdar_6ae30481850162285f4f.glb", "elbow_r": "res://atelier/cast_house/generated/grajdar_19e7af5d0c2f153eb192.glb", "head": "res://atelier/cast_house/generated/grajdar_6caf568798e3495138e9.glb", "torso": "res://atelier/cast_house/generated/grajdar_b14db0278b41684e54a4.glb"}
  }},
  "grigore": {"story": {"after": ["Înainte să strângă fila sub șnurul cârpit, o întoarce spre scaunul din față. Amândouă rândurile se văd de acolo.", "Prinde fila sub șnurul cârpit, cu marginea în afară. Data viitoare va găsi îndreptarea fără să mai caute rândul greșit."], "title": "Portfila cu șnur cârpit"}, "visual": {
    "interior": {"head": "res://atelier/cast_house/generated/grigore_1c2a475e6400bf3927a5.glb", "torso": "res://atelier/cast_house/generated/grigore_7252d5d5d8accd926148.glb"}
  }},
  "iana": {"story": {"after": ["La schimbul rufelor, Iana pune iar scaunul la fereastră. Următorul om îl trage singur lângă pat. Fașa de la brâu rămâne împăturită.", "Omul se ridică lăsând fașa neatinsă pe spătar. Iana îi netezește muchia și păstrează fașa de schimb la brâu pentru când o cere cineva."], "title": "Fașa cu muchie cusută"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/iana_58e2c3369b20824889c2.glb", "elbow_r": "res://atelier/cast_house/generated/iana_58e2c3369b20824889c2.glb", "head": "res://atelier/cast_house/generated/iana_b58f02aefe479c93a991.glb", "hips": "res://atelier/cast_house/generated/iana_55bb8c0f66c02d7f41bd.glb", "torso": "res://atelier/cast_house/generated/iana_b80b034f9c5be1ebda0d.glb"}
  }},
  "ignat": {"story": {"after": ["Sub prispă, la o palmă de stâlp, pământul păstrează o adâncitură cât un sâmbure.", "Firul rămâne întins pe lemn. Lângă fiecare cot se vede o urmă de unghie; ultima e mai departe de celelalte."], "title": "Două spire de cânepă pe arătător"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/ignat_05b3b6765006a9aa1b1a.glb", "torso": "res://atelier/cast_house/generated/ignat_45f57f012aafb45d77b1.glb", "wrist_l": "res://atelier/cast_house/generated/ignat_7ad9f290a498839ad99e.glb"}
  }},
  "ileana": {"story": {"after": ["Ileana întoarce golul dintre flori spre potecă. La pasul următor, perechea din dreptul ei se dă în lături.", "Ileana lasă golul cununii spre tine. Bate măsura cu călcâiul, ca să poți prinde pasul de pe margine."], "title": "Cunună albă cu un loc gol"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/ileana_f9fc10814f345f14c338.glb", "hips": "res://atelier/cast_house/generated/ileana_60efa54c029cccde97d7.glb", "torso": "res://atelier/cast_house/generated/ileana_67e3db2bd8197d29e112.glb"}
  }},
  "ilie": {"story": {"after": ["Pe vârful ros rămâne o dungă de cretă. Ilie pune creta la îndemână pentru măsura următoare.", "Ilie îndreaptă colțul șablonului și-l strecoară sub șnur, cu data în sus. Lasă loc sub șnur pentru încă o foaie."], "title": "Vârful ros al calapodului"}, "visual": {
    "court": {"head": "res://atelier/cast_house/generated/ilie_04c1ba5810c995212177.glb", "torso": "res://atelier/cast_house/generated/ilie_a8f0722734e25813d273.glb"}
  }},
  "ilinca": {"story": {"after": ["Ilinca pune fila cu pragul strâmb între mărturii. Lasă capătul firului roșu ieșit de sub clapă, ca s-o poată scoate fără să răsfoiască teancul.", "Ilinca întoarce fila cu umbra spre deschizătură. Prinde firul roșu mai lejer; când va desface legătura, umbra va ieși prima la lumină."], "title": "Fir roșu la dosul filelor"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/ilinca_a3b5e0fe49aaf1645fd5.glb", "torso": "res://atelier/cast_house/generated/ilinca_6f00605669f8c45c6969.glb"}
  }},
  "ionut": {"story": {"after": ["Safta șterge scândura cu cârpa lui Ionuț. Când pornește roata, îi lasă loc lângă ea, să-i dea el semnul.", "Cârpa cu trei împunsături rămâne lângă cerc. Când Safta mătură făina, se oprește la linie."], "title": "Cârpa de făină cu trei împunsături"}, "visual": {
    "trace": {"ground": "res://atelier/cast_house/generated/ionut_efbed9a24c62349d770c.glb"},
    "vale": {"head": "res://atelier/cast_house/generated/ionut_9f35968a9f4028696faf.glb", "torso": "res://atelier/cast_house/generated/ionut_67dbe10edf8a936e575a.glb"}
  }},
  "iovan": {"story": {"after": ["Iovan își întoarce încheietura liberă. Pe manșeta de piele, semiluna arsă stă chiar deasupra degetului mare, acolo unde mâna apucă mânerul.", "Iovan întinde mâna liberă și o oprește la o palmă de lucru. Manșeta cu semiluna mai stă o clipă în aer, cât ar aștepta un semn de la ucenic."], "title": "Semiluna arsă pe manșeta de piele"}, "visual": {
    "beyond": {"elbow_l": "res://atelier/cast_house/generated/iovan_c18fb2ade25557261218.glb", "head": "res://atelier/cast_house/generated/iovan_3ba93c47e26f004cefea.glb", "torso": "res://atelier/cast_house/generated/iovan_2d9ca014c7f0bd32b300.glb"},
    "court": {"elbow_l": "res://atelier/cast_house/generated/iovan_cf82350634dcbb0ea1a3.glb", "head": "res://atelier/cast_house/generated/iovan_af2b1c4894452ff3402d.glb", "torso": "res://atelier/cast_house/generated/iovan_ec441f0f1879c5107f8f.glb", "upper_l": "res://atelier/cast_house/generated/iovan_5904a2f27c558f472047.glb", "upper_r": "res://atelier/cast_house/generated/iovan_5904a2f27c558f472047.glb"},
    "court_bout": {"chest": "res://atelier/cast_house/generated/iovan_bc40fc8fb1d08c922038.glb", "elbow_l": "res://atelier/cast_house/generated/iovan_8739dbdd4f71d40cb288.glb", "head": "res://atelier/cast_house/generated/iovan_2b0a5bb28c9d4378a781.glb"}
  }},
  "irina": {"story": {"after": ["A doua zi, Irina strânge nodul alb și lasă cana lângă omul de pe laviță. Se trage spre ușă. Omul nu ridică ochii.", "Mai târziu, ușa rămâne la o palmă de toc. Când scârțâie lemnul, Irina își ia degetele de pe nodul alb și face loc în prag."], "title": "Nodul alb de la marginea vălului"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/irina_6dee414e594a970e6817.glb", "torso": "res://atelier/cast_house/generated/irina_2ab4abeee98104f65814.glb"}
  }},
  "lazar": {"story": {"after": ["Paznicul merge până la capătul stâlpului și înapoi. Pe mal rămân urmele opincilor, iar degetul mare îi stă pe nasturele de corn fără să-l mai frece.", "Paznicul trece nasturele ros prin butoniera manșetei. În crăpătura stâlpului rămâne o adâncitură rotundă, cât o unghie."], "title": "Un nasture de corn între nasturii de cositor"}, "visual": {
    "beyond": {"elbow_l": "res://atelier/cast_house/generated/lazar_d87ea3be329f63ed3695.glb", "elbow_r": "res://atelier/cast_house/generated/lazar_1f101967b0979dbc8ab9.glb", "head": "res://atelier/cast_house/generated/lazar_71442f09b03ca3f7bc2c.glb", "torso": "res://atelier/cast_house/generated/lazar_2beebcc5471807f5d7aa.glb"},
    "beyond_bout": {"chest": "res://atelier/cast_house/generated/lazar_1909c3c82454281d5d58.glb", "elbow_l": "res://atelier/cast_house/generated/lazar_94f864d65bee7390584a.glb", "head": "res://atelier/cast_house/generated/lazar_37014688964d230a3b02.glb"}
  }},
  "lina": {"story": {"after": ["Varul proaspăt a albit gura buzunarului. Lina lasă bagheta cu vârful în sus, la îndemână pentru semnul de după ploaie.", "Lina își pune bagheta în buzunar. Pe lavița străjii lasă cârpa împăturită, cu un colț afară pentru mâna care o va ridica."], "title": "Bagheta cu var din buzunarul peticit"}, "visual": {
    "copper": {"head": "res://atelier/cast_house/generated/lina_112a453c2cef22a59c96.glb", "torso": "res://atelier/cast_house/generated/lina_a644f3aab68ad02447ef.glb"}
  }},
  "logofat": {"story": {"after": ["La vizita următoare, fila stă tot spre ușă, prinsă sub cotul lui. Logofătul își ridică brațul când musafirul arată un rând.", "La vizita următoare, o pană de fag ține piciorul mesei. Logofătul își ține palma pe blat cât musafirul încearcă măsura."], "title": "Nasturele-talger, ros pe o margine"}, "visual": {
    "interior": {"head": "res://atelier/cast_house/generated/logofat_a6729d9d9e59570b3451.glb", "torso": "res://atelier/cast_house/generated/logofat_742b852a6170d6c130e6.glb"}
  }},
  "luca": {"story": {"after": ["Luca îndoaie fâșia din buzunar la lățimea palmei tale, fără să șteargă cuta veche. Când întinde cleștele altcuiva, are de unde lua amândouă măsurile.", "Luca întoarce fâșia pe dos și ia pe ea lățimea conturului din cenușă. La un capăt lasă loc: mâna care vine după a ta își pune singură semnul."], "title": "Două locuri netede pe brațele cleștelui"}, "visual": {
    "beyond": {"torso": "res://atelier/cast_house/generated/luca_250e54852da2a81b9093.glb"},
    "folk": {"head": "res://atelier/cast_house/generated/luca_f57af3901172d42989f6.glb"},
    "glass": {"torso": "res://atelier/cast_house/generated/luca_250e54852da2a81b9093.glb"},
    "vale": {"head": "res://atelier/cast_house/generated/luca_0d53e9724f43b577db9c.glb", "torso": "res://atelier/cast_house/generated/luca_020ccdf8a4320b2c3218.glb"}
  }},
  "maica": {"story": {"after": ["Maica se apleacă spre roată. Pânza cu mărgica atinge spița fără sunet, iar primul lucru care se aude este glasul ei.", "Maica întoarce capul spre apă. Nodul de la tâmplă rămâne mut; din el iese numai capătul verde al aței, ud de la roată."], "title": "Mărgica de aramă, cu ața înverzită de apă"}, "visual": {
    "copper": {"head": "res://atelier/cast_house/generated/maica_59eaf088c2808fafa760.glb", "hips": "res://atelier/cast_house/generated/maica_62edeebaef49cc8f1a27.glb", "torso": "res://atelier/cast_house/generated/maica_09455d18df1ebcd99b41.glb"},
    "copper_bout": {"chest": "res://atelier/cast_house/generated/maica_819ff90ad9d76c3ba640.glb", "head": "res://atelier/cast_house/generated/maica_347c9fb341c46db2606a.glb"}
  }},
  "manea": {"story": {"after": ["Manea mătură pilitura cu dosul palmei. Lasă semnul alb pe nicovală și așază ciocanul cu coada spre ucenic.", "Bucata tăiată rămâne lângă nicovală. La lucrul mărunt, Manea mută palma pe capătul scurt și bate rar."], "title": "Coada ciocanului, netedă sub palmă"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/manea_29a3cb8053ef77664457.glb", "torso": "res://atelier/cast_house/generated/manea_b52a6299d97177a4c70c.glb", "wrist_r": "res://atelier/cast_house/generated/manea_d13c11742c0c5adbb04b.glb"}
  }},
  "marin": {"story": {"after": ["Marin își trage manșeta înapoi cu degetul mare și ține palma deschisă. Cu cealaltă mână bate tăblița de coapsă, o singură dată.", "Marin întoarce manșeta la cele două împunsături. Pe dosul pânzei au rămas dârele cuvintelor. Urmărește cu un deget săgeata de pe tăbliță."], "title": "Tăblița și manșeta cu două împunsături"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/marin_8146ddef845b01f907d1.glb", "head": "res://atelier/cast_house/generated/marin_4b0b3306de824a11d075.glb", "torso": "res://atelier/cast_house/generated/marin_cedb084726f9fbd75a03.glb"}
  }},
  "marioara": {"story": {"after": ["Mărioara netezește tivul pe genunchi și ține degetul pe colțul unde i-a fugit acul. Firul de rezervă rămâne strâns pe tăblița de la brâu.", "Mărioara măsoară cu degetul un loc lângă primul M, apoi trage un capăt de fir roșu de pe tăblița prinsă în brâu."], "title": "M-ul strâmb și firul roșu de la brâu"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/marioara_83fa8444a32b0fd25e1f.glb"},
    "folk": {"head": "res://atelier/cast_house/generated/marioara_6c3ad07413332297afa4.glb", "torso": "res://atelier/cast_house/generated/marioara_6cebf73ae8e93e7f7417.glb"}
  }},
  "mihai": {"story": {"after": ["Lângă opinca lui Mihai, cea a lui Petru are acum același capăt scurt scos într-o parte.", "Dimineața, Mihai trece pragul cu nodul făcut. Din ușă, Petru îi arată trei degete, fără să se aplece."]}, "visual": {
    "folk": {"ankle_l": "res://atelier/cast_house/generated/mihai_6e64d833b4724d4935d1.glb", "ankle_r": "res://atelier/cast_house/generated/mihai_bc518d7ceabc3fe21b56.glb", "head": "res://atelier/cast_house/generated/mihai_8af53f6e5cda9c212f4a.glb"}
  }},
  "mircea": {"story": {"after": ["Colțul îndoit rămâne afară din buzunar. Foaia se poate scoate fără să se rupă, iar sub rândul lui încape încă unul.", "A întors colțul îndoit către cusătură. Când își ridică mâna de pe buzunar, rămâne la vedere numai muchia albă."], "title": "Scrisoarea fără pecete"}, "visual": {
    "court": {"head": "res://atelier/cast_house/generated/mircea_9ec6ec0b37a5b777fec8.glb", "torso": "res://atelier/cast_house/generated/mircea_9e3ef7c36fb076ef9865.glb"},
    "vale": {"head": "res://atelier/cast_house/generated/mircea_78ed3b6a3ba0f4602d16.glb", "torso": "res://atelier/cast_house/generated/mircea_a491ee88db7ab2cc25e4.glb"}
  }},
  "muma": {"story": {"after": ["Coaja stă lângă cei doi puieți, cu miezul deschis spre drum. Făgașul cel proaspăt trece la o palmă de acele lor.", "Pe ocol, urma roții intră între două dâre de frunze. Pământul dintre puieți nu mai poartă nicio urmă proaspătă."], "title": "Coajă de brad rămasă pe piatră"}, "visual": {
    "duel": {"chest": "res://atelier/cast_house/generated/muma_b40d4db077a52f4b66eb.glb", "head": "res://atelier/cast_house/generated/muma_18464c489ba1764e5774.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/muma_318841a127d3796911bb.glb"}
  }},
  "nae": {"story": {"after": ["Nae apasă cu degetul petecul de la piept până simte fierul. Când lasă mănunchiul în cui, își ia mâna de pe cheile grele dintr-o dată.", "Nae trece degetul peste buzunarul gol. Ridică apoi cheile grele de pe masă, fără să le mai răsfire în palmă după cea de acasă."], "title": "Cheia fără dinți și buzunarul peticit"}, "visual": {
    "court": {"head": "res://atelier/cast_house/generated/nae_08ab007b1b45ab11694b.glb", "torso": "res://atelier/cast_house/generated/nae_f2d99b9937c62adcdc83.glb"}
  }},
  "neagu": {"story": {"after": ["La izvor, următorul om vede nodul și pune cana goală pe piatră. Neagu se trage într-o parte și îi face loc lângă el.", "Lângă ulciorul răsturnat, omul își lasă cana jos și-i arată lui Neagu cotul umflat. Vraciul se așază lângă el."], "title": "Nodul de in de pe ulcior"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/neagu_70bbe0abc214cb64ac4b.glb", "torso": "res://atelier/cast_house/generated/neagu_b30b2d74b4646016d4ea.glb"}
  }},
  "nefartatul": {"story": {"after": ["Colțul cusut rămâne deasupra crăpăturii. Dinspre potecă se poate prinde cu două degete.", "Pe fața tăbliței praful de cretă se oprește la petec. Dedesubt, un rând alb rămâne pentru altă mână."], "title": "Colțul tăbliței prins cu fir de in"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/nefartatul_2b4e44e2e0bcc0f9b6c5.glb", "torso": "res://atelier/cast_house/generated/nefartatul_08fad5eac31106790a77.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/nefartatul_7719e6c62903c59121c0.glb"}
  }},
  "nistor": {"story": {"after": ["La prag, unul dintre cei doi încearcă pana lăsată pentru semnal. Nistor își lasă mâna jos și așteaptă să-și audă numele.", "În galerie, Nistor ține pana nemișcată în palmă. Când fata bate în lemn, el mută un pas mai în dos și semnul tot se aude."], "title": "Pana cu buza bătută"}, "visual": {
    "glass": {"head": "res://atelier/cast_house/generated/nistor_2223342f55c6586e4172.glb", "torso": "res://atelier/cast_house/generated/nistor_128d71a262b967b92f19.glb"}
  }},
  "oana": {"story": {"after": ["Oana își șterge palma de pieptar și ține cana cu toarta spre ușă, la îndemâna cui intră. Buzunarul de pânză rămâne gol.", "Oana scoate din buzunarul pieptarului o cană mai mică. O șterge cu colțul ștergarului și o așază lângă cea veche."], "title": "Cana și buzunarul de pe pieptar"}, "visual": {
    "copper": {"head": "res://atelier/cast_house/generated/oana_7190b9a690e4383d3e58.glb", "torso": "res://atelier/cast_house/generated/oana_28039651d0f40ad81311.glb"}
  }},
  "onufrie": {"story": {"after": ["Săculețul zornăie când îl scutură. Alege încă o piatră albă pentru golul de la cot. La capătul șirului, brațul lui închide ușa până dispare dunga de lumină.", "Își strânge săculețul încă greu. De la piatra mare, un șir de urme o ia spre prag. Altul ține poteca, pe lângă chilie."], "title": "Săculețul cu pietre de prag"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/onufrie_08c5137f572824bed13b.glb", "torso": "res://atelier/cast_house/generated/onufrie_471405b9860a5c1021a5.glb"}
  }},
  "oprea": {"story": {"after": ["Cu manșeta albă la vedere, Oprea lasă mâna jos. Câinele de la poartă îi caută palma cu botul.", "Oprea trage firul de sub guler. Copilul îl salută pe nume și-i ține poarta până trece."], "title": "Cusătura de la schimbul de seară"}, "visual": {
    "vale": {"elbow_l": "res://atelier/cast_house/generated/oprea_18905e1bf8664e7433e4.glb", "head": "res://atelier/cast_house/generated/oprea_d9729f6ab69b48ed1634.glb", "torso": "res://atelier/cast_house/generated/oprea_a0e5e1fe333cac2d5147.glb"}
  }},
  "pavel": {"story": {"after": ["Banul stă culcat lângă cântar. Când omul ridică ochii din traistă, copilul lui se așază pe lavița pe care Pavel a tras-o lângă ei.", "Pavel strânge șnurul de la gura pungii peticite. Omul de lângă cântar își sprijină amândouă coatele pe locul lăsat liber."], "title": "Banul pe muchie și punga cusută"}, "visual": {
    "copper": {"elbow_r": "res://atelier/cast_house/generated/pavel_4de26c82040d6abb7d8d.glb", "head": "res://atelier/cast_house/generated/pavel_0f6a0e8ddc4b289ea351.glb", "torso": "res://atelier/cast_house/generated/pavel_195bbcd69754ad5402a1.glb"}
  }},
  "paznic_cioburi": {"story": {"after": ["Ciobul stă la o palmă de clanță. O unghie atinge muchia albă. Dinspre toc se întoarce o bătaie scurtă.", "O talpă atinge muchia ciobului din mers. Lemnul răspunde surd, iar praful tresare în crăpătură."], "title": "Ciobul din dreptul gurii, cu muchia tocită"}, "visual": {
    "glass_bout": {"chest": "res://atelier/cast_house/generated/paznic_cioburi_e7c7bd06dd6a1465b348.glb", "head": "res://atelier/cast_house/generated/paznic_cioburi_3bac47c202d1f7cd67ef.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/paznic_cioburi_71ee15eb61b4b818bb9c.glb"}
  }},
  "petru": {"story": {"after": ["Pe lemn, crestătura izvorului e lată. Lângă ea e una cât unghia: izvorul găsit de Mihai. Din cusătura hainei iese un vârf de pană verde.", "Săgeata de pe prag arată înăuntru. Petru netezește pana prinsă de petic, apoi își potrivește pasul după pașii lui Mihai."], "title": "Săgeată scurtă, pană verde"}, "visual": {
    "folk": {"elbow_l": "res://atelier/cast_house/generated/petru_3b732c08abac1a6d602c.glb", "head": "res://atelier/cast_house/generated/petru_e857d178b582ddcebeca.glb", "torso": "res://atelier/cast_house/generated/petru_db8de4d591113229d8b0.glb"},
    "glass": {"torso": "res://atelier/cast_house/generated/petru_e35f7b20afa78ca57f6e.glb"}
  }},
  "petru_taietor": {"story": {"after": ["Seara, cobelița stă proptită de tăblia patului. Când Petru o culcă sub pat, cine vine de la fântână lasă găleata lângă căpătâi, cu toarta culcată, să nu sune.", "Pe pervaz, cana stă cu gura în jos. Iana trece de două ori pe lângă ea și n-o întoarce. Petru doarme cu pânza de cânepă împăturită sub obraz."], "title": "Cobelița culcată, cu pânza lângă urma umărului"}, "visual": {
    "trace": {"ground": "res://atelier/cast_house/generated/petru_taietor_0f07fbd04232b6b7fdfe.glb"}
  }},
  "rada": {"story": {"after": ["Rada șterge pilitura cu pânza din buzunar. Întoarce răbojul cu muchia albă spre cei care își așteaptă rândul.", "Rada lasă lemnul cu tăietura în sus, departe de jumătatea ei. Împinge scaunul liber spre masă, la îndemâna celui care va potrivi bucățile."], "title": "Muchia păstrată pentru mâna celuilalt"}, "visual": {
    "copper": {"head": "res://atelier/cast_house/generated/rada_0fc616f54f5021e17220.glb", "torso": "res://atelier/cast_house/generated/rada_25dcbeca55c20a784978.glb"}
  }},
  "radu": {"story": {"after": ["Pecetea îi rămâne la piept. Pe masă sunt două străchini și hârtia întoarsă: duminică, scris de mâna oaspetelui.", "Pecetea îi rămâne la piept. Sub foaia de la poartă, cineva a scris „Mai încape unul?”. Radu trage încă un scaun."], "title": "Pecetea de conac pe șnur auriu"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/radu_4b0d5f30a85ec7c69a78.glb"},
    "interior": {"torso": "res://atelier/cast_house/generated/radu_bf453c49ae3167ba4a31.glb"},
    "vale": {"torso": "res://atelier/cast_house/generated/radu_92337113d17f03f61681.glb"}
  }},
  "ruxandra": {"story": {"after": ["Ruxandra scoate peticul de lână de sub punte și îl ține peste oglindă cât omul de jos trage aer. Apoi îi mai dă o sclipire.", "Peticul rămâne prins la piept. Ruxandra își așază degetul lângă colțul mat; omul de la piciorul potecii îi răspunde cu o singură lumină."], "title": "Peticul pentru oglinda de semnal"}, "visual": {
    "glass": {"head": "res://atelier/cast_house/generated/ruxandra_1661659a694a86719cf0.glb", "torso": "res://atelier/cast_house/generated/ruxandra_4987ec8d4482e2976aa2.glb"}
  }},
  "safta": {"story": {"after": ["Fâșia tivită din buzunarul șorțului stă peste sârmă. Safta își mută degetele și lasă loc la semn pentru încă o mână.", "Pe scândură, lângă sita nouă, rămâne colacul de sârmă din șorț. Sita veche stă cu crăpătura întoarsă spre lumină."], "title": "Sita cu buza cusută cu sârmă"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/safta_83227f71561dc04bd666.glb", "hips": "res://atelier/cast_house/generated/safta_a3036af1ee8a92ab56d7.glb", "torso": "res://atelier/cast_house/generated/safta_d5e33b1028c18eadb8fa.glb"}
  }},
  "sanda": {"story": {"after": ["A doua seară, vecina vede iar degetarul pe pervaz. De data asta vine cu mâinile goale și își trage singură scaunul.", "Când pânza bate de șipcă, vecinele lasă lucrul de cusut pe laviță. Sanda îl ia abia dimineața."], "title": "Degetarul de aramă lângă tivul prins în gherghef"}, "visual": {
    "trace": {"ground": "res://atelier/cast_house/generated/sanda_8b727cbf1385f872fc34.glb"}
  }},
  "sandu": {"story": {"after": ["Sandu bate de două ori cu muchia cârligului în loitră. Din capul carului vin înapoi două bătăi, iar el își sprijină iar cotul peticit pe frână.", "Sandu rupe o fâșie din cârpa de pe pălărie și o leagă de spița din urmă. Restul cârpei rămâne înnodat pe calotă, pentru curba următoare."], "title": "Cârligul tocit și cârpa înnodată pe pălărie"}, "visual": {
    "copper": {"elbow_l": "res://atelier/cast_house/generated/sandu_98b7940f91bceef42580.glb", "head": "res://atelier/cast_house/generated/sandu_d317b2f94ec764f4e941.glb", "torso": "res://atelier/cast_house/generated/sandu_894080a5049ae57d1578.glb", "wrist_r": "res://atelier/cast_house/generated/sandu_2a956742e85ed0fd5dac.glb"}
  }},
  "sanziana": {"story": {"after": ["Cu degetul, Sânziana desenează un cerc peste petecul buzunarului. Se oprește în mijloc, unde ar încăpea para, și își mută cotul ca să facă loc lângă ea.", "Sânziana trece degetul peste cele trei împunsături ale petecului, una după alta. La ultima ridică mâna și o întinde cu palma în sus, către musafir."], "title": "Para, pietrele și buzunarul peticit"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/sanziana_f7a11ae87503f67a4617.glb"},
    "folk": {"torso": "res://atelier/cast_house/generated/sanziana_a3716ad0f6d0b41487bd.glb"},
    "vale": {"head": "res://atelier/cast_house/generated/sanziana_0e377fbe4c2a00e74982.glb"}
  }},
  "sava": {"story": {"after": ["La rândul următor, Sava strânge peticul de pe piept cât ține pauza. Cei de la strană îl urmează după răsuflare, fără să se uite la lemn.", "Sava își lasă peticul în pace și întoarce tăblița spre vecinul de strană. La rândul următor, degetul vecinului găsește primul crestătura fără nume."], "title": "Crestătură fără literă în lemnul stranei"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/sava_c27fd621352bae68d4bb.glb", "elbow_r": "res://atelier/cast_house/generated/sava_c27fd621352bae68d4bb.glb", "head": "res://atelier/cast_house/generated/sava_c36ce93e1fbebb2957a4.glb", "hips": "res://atelier/cast_house/generated/sava_613ce8ca5002139e1d0d.glb", "torso": "res://atelier/cast_house/generated/sava_1d30e050b41ced55bbb7.glb", "upper_l": "res://atelier/cast_house/generated/sava_da722d63ac820391bd24.glb", "upper_r": "res://atelier/cast_house/generated/sava_da722d63ac820391bd24.glb"}
  }},
  "serban": {"story": {"after": ["Cleștele strâmb stă cu falca în sus, în fața celui bun. Șerban își pune antebrațul lângă el: dunga arsă de pe mânecar cade în dreptul fălcii care a sărit.", "Cleștele strâmb atârnă în cuiul uneltelor de probă, sub cel drept. Șerban udă cârpa de la brâu și o lasă pe mânere, pentru prima mână care îl ia."], "title": "Falca îndoită și dunga arsă de pe mânecar"}, "visual": {
    "copper": {"elbow_r": "res://atelier/cast_house/generated/serban_2ed51b6bb902a8510129.glb", "head": "res://atelier/cast_house/generated/serban_4ee1665e98a4be78e7c6.glb", "torso": "res://atelier/cast_house/generated/serban_026c8a761a42910c2f84.glb"}
  }},
  "sima": {"story": {"after": ["Sima leagă jumătatea fără sare lângă covrigul strâmb de la pălărie. Pe șnurul de socotit nu mută niciun covrigel.", "Sima așază covrigul întreg pe scândura tarabei. Degetul mare îi ajunge la șnurul de socotit de pe vestă, apoi îl lasă să atârne."], "title": "Covrigul strâmb legat de pălărie"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/sima_3ee4f6aa2c45ab64d0fc.glb", "torso": "res://atelier/cast_house/generated/sima_b0e9b5d3506dbee4a70a.glb"}
  }},
  "sima_negustor": {"story": {"after": ["Sima își îndeasă năframa la loc și bate cu degetul în eticheta prinsă jos. Prețul rămâne la vedere și cât e plecat după marfă.", "Fetița își ține panglica lângă colțul albăstrit al năframei, să le compare. Sima răsfiră din nou mostrele pe scândură, pentru mâna care vine după ea."], "title": "Năframa albăstrită prinsă la brâu"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/sima_negustor_9603b5e0bf388d102940.glb", "torso": "res://atelier/cast_house/generated/sima_negustor_fc7defc75032789bb0ec.glb"}
  }},
  "smaranda": {"story": {"after": ["Olărița își șterge palmele de șorț până nu mai rămâne lut pe ele. Nu mai trece cu degetul peste toartă; urma mică rămâne cum a lăsat-o.", "Olărița rupe în două pielița de netezit de la brâu. O bucată o ține în palmă, pe cealaltă o lasă udă pe marginea șorțului, pentru cine vine."], "title": "Pielița udă cu care n-a netezit toarta"}, "visual": {
    "beyond": {"elbow_l": "res://atelier/cast_house/generated/smaranda_89ad5650bb7a5bc6f1b1.glb", "elbow_r": "res://atelier/cast_house/generated/smaranda_10175d292e0b8103e358.glb", "head": "res://atelier/cast_house/generated/smaranda_968e7f345325ff4d5b41.glb", "hips": "res://atelier/cast_house/generated/smaranda_c2f5dc30171f57d65f22.glb"}
  }},
  "soimu": {"story": {"after": ["Șoimu trage nodul pânzei spre genunchi. Face un pas, apoi se oprește când îl aude pe bunicul său trăgând aer.", "Șoimu lasă lângă stâlp loc de-o palmă pentru teacă. Își ia teaca înapoi abia după ce bunicul își termină vorba."], "title": "Teaca ce bate la genunchi"}, "visual": {
    "beyond": {"elbow_r": "res://atelier/cast_house/generated/soimu_cc0cbd005b04fc8a71ad.glb", "head": "res://atelier/cast_house/generated/soimu_1beffb7700d7bc15cfd8.glb", "torso": "res://atelier/cast_house/generated/soimu_884fbaffabdc2635320e.glb"}
  }},
  "stana": {"story": {"after": ["La strungă, Stana își îndeasă colțul cârpit sub nod și coboară iar lângă bâtă. Așteaptă să se așeze puiul înainte să deschidă trecerea.", "La strungă, Stana își îndeasă colțul cârpit sub nod și ridică palma spre pui. Fluieră doar câinilor mari; pe el îl trece cu semnul."], "title": "Colțul cârpit al basmalei roșii"}, "visual": {
    "vale": {"head": "res://atelier/cast_house/generated/stana_0e4ebe6785b94644f698.glb", "torso": "res://atelier/cast_house/generated/stana_673402dcdeaac9f81360.glb"}
  }},
  "stanca": {"story": {"after": ["Stanca apasă broșa la piept și încercuiește pe tăbliță prețul lemnului. La masa următoare, îl cheamă întâi pe cel așezat lângă ușă.", "Stanca ține un deget pe urechea cositorită a broșei. Când se așază pârgarii, îi face loc lângă masă celui care a ținut ușa."], "title": "Broșa cu urechea cositorită"}, "visual": {
    "court": {"head": "res://atelier/cast_house/generated/stanca_95d80c9d70029e489b31.glb", "hips": "res://atelier/cast_house/generated/stanca_5e09f1b43410cad3e867.glb", "torso": "res://atelier/cast_house/generated/stanca_23745a22f906c769e68d.glb"}
  }},
  "strigoi": {"story": {"after": ["În brumă rămâne pâinea desenată lângă palmă. Linia are o deschizătură cât o bucată de coajă ruptă.", "Când îți desfaci mâinile, bruma dintre ele e încă întreagă. În umbra palmelor tale s-au limpezit, pe rând, vârfurile celor cinci degete."], "title": "Urma unei palme în brumă"}, "visual": {
    "duel": {"chest": "res://atelier/cast_house/generated/strigoi_7c6b7adad92dc996d152.glb", "head": "res://atelier/cast_house/generated/strigoi_0261a049c86aeff72564.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/strigoi_f65ede0c3a275ad85e17.glb"}
  }},
  "stroe": {"story": {"after": ["La schimb, cel nou caută porunca pe dosul ușii. Stroe îi ține felinarul până găsește singur primul rând.", "Când începe ploaia, străjerul spune celui de schimb ce are de făcut întâi. Stroe își trece degetul peste ceara crăpată și-l lasă să termine."], "title": "Ceara crăpată de la zăvor"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/stroe_3cc32d616d1bae9d9051.glb", "elbow_r": "res://atelier/cast_house/generated/stroe_3cc32d616d1bae9d9051.glb", "head": "res://atelier/cast_house/generated/stroe_12b40c6104459810453f.glb", "torso": "res://atelier/cast_house/generated/stroe_c9a04f01b300bb5d2a04.glb", "upper_l": "res://atelier/cast_house/generated/stroe_5fb18beb98a01b5f64ad.glb", "upper_r": "res://atelier/cast_house/generated/stroe_5eac701fe110acdaae23.glb"}
  }},
  "tecla": {"story": {"after": ["Tecla apasă cu degetul cele trei fire noi. Se așază acolo unde ai stat tu, cu călcâiul pe scândură.", "Tecla netezește dosul cu palma, apoi trage muchia lăsată liberă peste vârfurile opincilor."], "title": "Muchia răsucită a rogojinii"}, "visual": {
    "beyond": {"elbow_l": "res://atelier/cast_house/generated/tecla_60d5cc0bc4ccae5d3d4a.glb", "elbow_r": "res://atelier/cast_house/generated/tecla_f6d2615c55f62d7e9214.glb", "head": "res://atelier/cast_house/generated/tecla_493aa17ee8bf34769208.glb", "hips": "res://atelier/cast_house/generated/tecla_ec992ab0453fce9a1834.glb", "wrist_r": "res://atelier/cast_house/generated/tecla_91ba543cc58c93a07a55.glb"}
  }},
  "toader": {"story": {"after": ["Un trecător se oprește să tragă cu urechea la prag. Toader îl poftește mai departe, cu degetul în crestătură; nu bate cu toiagul.", "Omul de pe laviță arată cu degetul, pe lemnul mesei, cum i s-a strâmbat hotarul. Toiagul rămâne sub masă, cu crestătura în sus."], "title": "Crestătura tocită de sub mânerul toiagului"}, "visual": {
    "folk": {"head": "res://atelier/cast_house/generated/toader_70e8df43da28f0b7c20e.glb", "torso": "res://atelier/cast_house/generated/toader_28447af5dc748a58ebff.glb", "wrist_r": "res://atelier/cast_house/generated/toader_9eb939aed913c32b5835.glb"}
  }},
  "toma": {"story": {"after": ["Toma bate de două ori în lemn, rar, numai cu două degete. Ține palma lipită de scândură până se stinge a doua bătaie.", "Toma scoate cârpa de sub brâu și o întinde lângă el. Lasă fierul pe ea fără zgomot, apoi strânge nodul fâșiei albe de la încheietură."], "title": "Fâșie albă înnodată deasupra încheieturii"}, "visual": {
    "beyond": {"elbow_r": "res://atelier/cast_house/generated/toma_283188023499fe9f48ce.glb", "head": "res://atelier/cast_house/generated/toma_a42636fc8905da4be7d4.glb", "torso": "res://atelier/cast_house/generated/toma_baf466a6b69457bc393c.glb", "wrist_r": "res://atelier/cast_house/generated/toma_448c0eb92e890b55464f.glb"}
  }},
  "tudora": {"story": {"after": ["La mal, Tudora arată pe inelul de la piept pe unde se întoarce paiul. Copiii încearcă nodul pe uscat înainte să lege alt semn.", "Când apa mută unul dintre fire, Tudora îl întinde la loc cu părinții. Le arată pe inelul de la piept cum se strânge legătura udă."], "title": "Inelul de stuf prins la piept"}, "visual": {
    "copper": {"head": "res://atelier/cast_house/generated/tudora_87ce982a247a28fde9c1.glb", "hips": "res://atelier/cast_house/generated/tudora_a35a1b9adc8260f3bebe.glb", "torso": "res://atelier/cast_house/generated/tudora_608ccacb067eb52d5387.glb"}
  }},
  "tudosia": {"story": {"after": ["Trece capătul înnodat peste petec. De data asta nu mai trage de el: își deschide palma sub sculul întreg.", "Firul rămâne prins de piciorul mesei. Șterge cu mâneca un cot de tăblie, până unde poate ajunge altă mână."], "title": "Fusul lustruit și petecul care prinde firul"}, "visual": {
    "court": {"elbow_l": "res://atelier/cast_house/generated/tudosia_6a2dda2f2a81f7050c29.glb", "head": "res://atelier/cast_house/generated/tudosia_6d8afa545500652b1306.glb", "hips": "res://atelier/cast_house/generated/tudosia_3bf81afdec72c7546282.glb"}
  }},
  "veta": {"story": {"after": ["Veta întoarce tăblița de la piept și zgârie pe dos cotul potecii. Mai lasă loc pentru un cot, dacă va fi nevoie.", "Veta trece degetele de pe tăblița de la piept pe lemnul pragului. Din crestătura proaspătă scoate o așchie cât un fir de păr."], "title": "Semnul cheii pe o tăbliță de fag"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/veta_ac50130b58010ab511d0.glb", "torso": "res://atelier/cast_house/generated/veta_fdc864bf4daeb3135fde.glb"}
  }},
  "vochita": {"story": {"after": ["Când vine Dinu, colțul cu floarea rămâne la vedere. Vochița își lasă palma deschisă lângă tiv și îi face loc pe laviță.", "Când vine Dinu, Vochița îi arată ultima împunsătură. Dinu se apleacă; ea lasă pânza întinsă și îi arată de unde încep florile."], "title": "Floarea de lângă firul desfăcut"}, "visual": {
    "court": {"head": "res://atelier/cast_house/generated/vochita_90d1fd52ed85b2f77639.glb", "torso": "res://atelier/cast_house/generated/vochita_addccbccd7165a0a983f.glb"}
  }},
  "zgrip": {"story": {"after": ["Vârful ars tresare la fiecare adiere. Când se întoarce spre apus, umbra aripii alunecă pe pragul cuibului.", "O pietricică ține cotorul înfipt lângă ieșitură. Umbra aripii rămâne sus până dincolo de vârful ars."], "title": "Pană aurie cu vârful ars"}, "visual": {
    "duel": {"chest": "res://atelier/cast_house/generated/zgrip_fb614d5a8d28a7e8be86.glb", "head": "res://atelier/cast_house/generated/zgrip_cb987de51780a2c3b81f.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/zgrip_8b60670aade8f11a3800.glb"}
  }},
  "zmeu_batran": {"story": {"after": ["Bucla nestrânsă a rămas largă. Capătul ros al funiei stă la vedere.", "Pe lemn rămâne funia. Lângă ea, între două crestături, e loc neted cât capul unui cui."], "title": "Nodul păstrat la piept"}, "visual": {
    "beyond": {"head": "res://atelier/cast_house/generated/zmeu_batran_e0fa7f656e008235680f.glb", "torso": "res://atelier/cast_house/generated/zmeu_batran_0573731d27b3fa4af8e8.glb"},
    "beyond_bout": {"chest": "res://atelier/cast_house/generated/zmeu_batran_8ceb1fdcb8fe546e59ea.glb", "head": "res://atelier/cast_house/generated/zmeu_batran_5bdfacf196b2eec7d3ff.glb"},
    "duel": {"chest": "res://atelier/cast_house/generated/zmeu_batran_6647a1d4fac50dc51da0.glb", "head": "res://atelier/cast_house/generated/zmeu_batran_1e9d8aa32b4e90c29bad.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/zmeu_batran_e93ac94202a0cdf0e6b2.glb"}
  }},
  "zmeu_tanar": {"story": {"after": ["Lemnul păstrează două adâncituri cât unghia. La capătul lor, solzul stă cu vârful întors spre mâna celui care vine dinspre fierărie.", "După răspunsul de peste apă se mai aude numai râul. În lemn, solzul nu mai tremură."], "title": "Solzul crăpat, la semnul de bătaie"}, "visual": {
    "duel": {"chest": "res://atelier/cast_house/generated/zmeu_tanar_3109815846dc1e5af96c.glb", "head": "res://atelier/cast_house/generated/zmeu_tanar_7dac276c624eee3e7d4e.glb"},
    "trace": {"ground": "res://atelier/cast_house/generated/zmeu_tanar_07e247dd18a9040ddf92.glb"}
  }}
}
