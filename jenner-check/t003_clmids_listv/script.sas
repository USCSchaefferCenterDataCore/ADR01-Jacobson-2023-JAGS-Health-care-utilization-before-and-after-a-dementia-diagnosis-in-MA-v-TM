/* clmids.sas - %listv macro caller
   Jenner bundle note: sample/clmids.sas defines %listv() (a token-list expansion
   macro used throughout the repo's claim-processing pipeline to build variable
   lists like "&pref&typ&sfx" for each claim type - e.g. "inbcarrier2015 indme2015
   inhha2015 ...") but the file itself only ever calls it inside %oneyear(), which
   needs %include "../header.sas" and years of real Medicare claim libraries that
   can't be reproduced here. This bundle copies %listv unchanged and writes a small
   caller that exercises it exactly the way clmids.sas does: expanding a claim-type
   list into a prefixed/suffixed variable list, then using that list in a real
   DATA step against a small synthetic dataset (no patient data - a fabricated
   6-row roster of claim-type indicator flags). */

options compress=yes nocenter ls=150 ps=200 errors=5 mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;

***** Macro for listing variables - copied verbatim from sample/clmids.sas;

%macro listv(pref,types,sfx=);
    %let i=1;
    %let typ=%scan(&types,&i);
    %do %while (%length(&typ)>0);
        &pref&typ&sfx
        %let i=%eval(&i+1);
        %let typ=%scan(&types,&i);
    %end;
%mend;

* Synthetic stand-in claim-type indicator roster - fabricated bene_id and
  0/1 flags, no real beneficiary or claims data;
data work.roster;
	length bene_id $8 bcarrier2015 dme2015 hha2015 hospice2015 3;
	input bene_id $ bcarrier2015 dme2015 hha2015 hospice2015;
	datalines;
SYN0001 1 0 0 0
SYN0002 1 1 0 0
SYN0003 0 0 1 0
SYN0004 1 0 0 1
SYN0005 0 1 0 0
SYN0006 1 1 1 1
;
run;

%let types=bcarrier dme hha hospice;

* Same use as clmids.sas: %listv expands the claim-type list into a
  prefixed/suffixed variable list for a KEEP statement;
data work.claimflags;
	set work.roster (keep=bene_id %listv(pref=,types=&types,sfx=2015));
	nclaimtypes = sum(of %listv(pref=,types=&types,sfx=2015));
	has_any_claim = (nclaimtypes > 0);
run;

proc print data=work.claimflags noobs;
run;

proc freq data=work.claimflags;
	table has_any_claim;
run;
