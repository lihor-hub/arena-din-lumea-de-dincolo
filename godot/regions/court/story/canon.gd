extends RefCounted
## Shared tables for the other court lanes. Nothing here mutates state.

## Display name -> [role, where they stand, what they want]. Speakers in scenes.gd use these names.
const CAST := {
	'Voievodul Mircea': ['voievodul, cel care scrie', 'court.mircea', 'Să nu mai poarte nimeni pana după el, mai ales fiica lui. A scris un nume la fiecare șapte ani ca să nu aleagă clopotul un copil.'],
	'Ilinca': ['fiica lui Mircea, nepoata lui Stroe, însoțitoare', 'court.watch', 'Numele înapoi la familii, fără să-și piardă tatăl. Hotărăște singură unde stă la judecată.'],
	'Costea': ['vătaful de altădată, martor în custodie', 'court.costea, lângă court.cell', 'Numele mamei lui, Smaranda, ca să aibă pentru cine să spună adevărul.'],
	'Străjerul Dinu': ['străjerul care l-a dus pe Costea în cetate, tatăl Sânzianei', 'court.dinu', 'Să știe de ce numără până la patru.'],
	'Anica, brutăreasa': ['brutăreasa din piață, nașa Sânzianei', 'court.anica', 'Coace în fiecare dimineață o plăcintă cu vișine pentru cineva pe care nu-l știe.'],
	'Marin, băiatul de poartă': ['băiatul de poartă, strigă porunca în locul pristavului răgușit', 'court.marin', 'Să fie ascultat. Duce lucrurile nimănui într-o șură.'],
	'Iana, de la bolniță': ['îngrijitoarea bolniței', 'court.iana, apoi court.beds și court.laundry', 'Să-și vindece bolnavii de un dor fără obiect. Ține al patrulea pat liber.'],
	'Dascălul Sava': ['dascălul bisericii de lemn, ține crestăturile pomenirii', 'court.sava', 'Să poată citi cu glas crestăturile fără nume.'],
	'Jupâneasa Stanca': ['starostea breslelor, vorbește în numele celor doisprezece pârgari', 'court.stanca, lângă court.bench', 'O judecată cântărită de două ori. Breasla cumpără pânză de la Sanda, iar Mărioara o ajută.'],
	'Femeia cu fusul': ['torcătoare din piață, una din cei cu dor fără chip', 'court.fus', 'Desface mereu același fir. Semnul ei din pomelnic e fusul.'],
	'Banul Stroe': ['comandantul porților, fratele soției moarte a lui Mircea', 'court.hall', 'O plată la vedere: sorți trași în biserică, numele scrise pe perete. Se teme sincer de ce bate dincolo de hotar și vrea jilțul.'],
	'Vochița': ['soția lui Dinu, bolnavă de dor fără chip', 'court.beds', 'Să audă numele fiicei din gura ei.'],
	'Nae, temnicerul': ['temnicerul, flămând și certat cu nevasta', 'court.keys', 'O plăcintă caldă și liniște.'],
	'Iovan': ['străjerul fără chip al Clopotului Morții, turnătorul care a plătit primul', 'court.belfry', 'Să nu urce nimeni fără să scrie. Își poate recunoaște numele turnat în buza clopotului.'],
	'Petru, tăietorul': ['tăietorul cu friguri de altădată, cară apă la bolniță', 'court.iana', 'Ambient. Doarme unde apucă.'],
}

## Site id -> [map name, suggested floor, staging note]. Existing market sites keep their ids.
## The map lists the eight landmarks first, followed by every other point on the same floor.
const SITES := {
	'court.entry': ['Poarta de Jos','market','Sosirea din vale.'],
	'court.dinu': ['Străjerul Dinu','market','Stația lui Dinu, lângă strajă. Prima scenă.'],
	'court.marin': ['Marin, băiatul de poartă','market','Lângă Poarta de Jos. Strigarea poruncii.'],
	'court.anica': ['Anica, brutăreasa','market','Taraba cu pâine și plăcinte.'],
	'court.mircea': ['Pridvorul lui Mircea','market','Mircea revine aici pentru numele Smarandei.'],
	'court.costea': ['Straja și Costea','market','Gratiile străjii. După verdict, Costea așteaptă aici.'],
	'court.register': ['Pomelnicul tăcut','market','Odaia dinspre zid, cu masa pomelnicului.'],
	'court.hall': ['Scara Sfatului','market','Banul Stroe stă pe scară.'],
	'court.postern': ['Zăvorul de serviciu','market','Poarta mică. Lupta „postern” numai dacă pomelnicul a mers la Ilinca.'],
	'court.church': ['Pridvorul pictat','market','Judecata pictată pe peretele bisericii de lemn.'],
	'court.font': ['Cristelnița','market · biserică','Cartea de botez lângă cristelniță.'],
	'court.sava': ['Dascălul Sava','market · biserică','Strana cu crestături.'],
	'court.belfry': ['Scara clopotniței','market · biserică','Clopotul Morții și Iovan. Lupta „bell”.'],
	'court.home': ['Leagănul din casa lui Dinu','market · case','Leagănul sub fereastră, plin cu surcele.'],
	'court.iana': ['Iana, de la bolniță','market · bolniță','Intrarea bolniței.'],
	'court.beds': ['Paturile bolniței','market · bolniță','Bolnavii de dor fără chip și Vochița.'],
	'court.laundry': ['Spălătoria bolniței','market · bolniță','Începutul pătrunderii pe sub ferestre.'],
	'court.keys': ['Cheile temniței','market · temniță','Nae la masa lui.'],
	'court.cell': ['Ferestruica lui Costea','market · temniță','Costea în custodie.'],
	'court.bench': ['Banca Sfatului','market · sală','Stanca și cei doisprezece pârgari.'],
	'court.witness': ['Locul martorilor','market · sală','Masa de judecată și împotrivirea lui Stroe.'],
	'court.ledger_guard': ['Odaia dinspre zid','market','Lupta „ledger” din noaptea de după judecată.'],
	'court.watch': ['Masa Ilincăi','market','Masa copiștilor. Recuzita urmează răspunsul court.watch.'],
	'court.copper': ['Poarta de Sus','market','Ieșirea spre câmpie, deschisă de court.watch când 17=0.'],
}

## Facts established here. Later chapters may build on them, not rewrite them.
const FACTS := [
	'Cine scrie un nume în Pomelnicul tăcut îl ține minte. Ceilalți uită.',
	'Se plătește la fiecare șapte ani. Dacă nu scrie nimeni, Clopotul Morții ia cel mai mic nume din cartea de botez.',
	'Acum șapte ani, Mircea zăcea în friguri și n-a scris. Clopotul a luat-o pe Sânziana, fiica lui Dinu și a Vochiței, la trei zile după botez. Anica i-a fost nașă.',
	'Mircea a răzuit numele vechi, dar le ține minte. Pe margine a lăsat semne: fus, cheie, ciocan, ulcior.',
	'Mama lui Costea se numea Smaranda. Cânta la roata olarului. A fost scrisă acum treizeci și cinci de ani, când Costea avea cinci ani. Ea trebuie să-și recunoască singură numele.',
	'Iovan a turnat Clopotul Morții și a plătit primul. Stă fără chip în clopotniță. Pana nu moare, ci trece la sânge, deci la Ilinca.',
	'Zmeul cel Bătrân i-a spus lui Costea că există altă plată. Mircea a refuzat vama fiindcă cerea arama pământului și mâinile care o scot.',
	'Pe pridvorul bisericii, Fârtatul și Nefârtatul țin un cântar: sate de o parte, nume de cealaltă.',
	'Anica își amintește ce nu putea ști: Sânziana la șapte ani, mâncând vișine. Legătura trece de hotar.',
]
