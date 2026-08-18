/*********************************************************************************************/
title1 'MA/FFS - Exclude SNP';

* Author: PF;
* Purpose: Identify SNP plans - any SNP in month;
* Input: Part D Characteristics File;
/* Jenner bundle note: mbsf.mbsf_abcd_2015 and pdch2015.plan_char_2015_extract are
   fully fabricated stand-ins (10 synthetic beneficiaries, made-up bene_id / contract_id /
   plan_id values) built inline with DATALINES so the macro logic below - unchanged from
   the source repo - can run without any real CMS beneficiary or plan data. The source
   loops over 2015 to 2018; this bundle runs the same macro body for a single year, which
   exercises identical logic. */

options compress=yes nocenter ls=150 ps=200 errors=5 mprint merror
	mergenoby=warn varlenchk=error dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

* Synthetic stand-in for mbsf.mbsf_abcd_2015 - fabricated bene_id, made-up Part D
  contract/plan ids per month, no real beneficiary data;
data mbsf_abcd_2015;
	length bene_id $8 bene_death_dt 8
		ptd_cntrct_id_01-ptd_cntrct_id_12 $5
		ptd_pbp_id_01-ptd_pbp_id_12 $3;
	format bene_death_dt mmddyy10.;
	input bene_id $ bene_death_dt mmddyy10. contract1 $ plan1 $;
	array ptd [*] ptd_cntrct_id_01-ptd_cntrct_id_12;
	array pln [*] ptd_pbp_id_01-ptd_pbp_id_12;
	do i=1 to 12;
		ptd[i]=contract1;
		pln[i]=plan1;
	end;
	drop i contract1 plan1;
	datalines;
SYN0001 . H1001 801
SYN0002 06/15/2015 H1001 801
SYN0003 . H2002 802
SYN0004 . H1001 801
SYN0005 . H3003 803
SYN0006 . H2002 802
SYN0007 09/30/2015 H3003 803
SYN0008 . H1001 801
SYN0009 . H2002 802
SYN0010 . H3003 803
;
run;

* Synthetic stand-in for pdch2015.plan_char_2015_extract - publicly-structured CMS
  contract/plan identifiers with a made-up snp_type flag, no real plan data;
data plan_char_2015_extract;
	length contract_id $5 plan_id $3 snp_type $2;
	input contract_id $ plan_id $ snp_type $;
	datalines;
H1001 801 0
H2002 802 C
H3003 803 D
;
run;

* Identify the beneficiaries with a complete Part C contract in all months from 2015;
%macro snp;
%let yr=2015;
data mbsf&yr.;
	set mbsf_abcd_&yr. (keep=bene_id bene_death_dt ptd_cntrct_id_01-ptd_cntrct_id_12 ptd_pbp_id_01-ptd_pbp_id_12);
	year=&yr.;
	array ptd [*] ptd_cntrct_id_01-ptd_cntrct_id_12;
	array pln [*] ptd_pbp_id_01-ptd_pbp_id_12;

	death_yr=year(bene_death_dt);
	death_mo=month(bene_death_dt);
	if death_mo=. then death_mo=12;

	do mo=1 to min(death_mo,12);
		month=mo;
		contract_id=ptd[mo];
		plan_id=pln[mo];
		output;
	end;
	keep bene_id year month contract_id plan_id;
run;

proc sql;
	create table mbsfsnp&yr. as
	select m.*, p.snp_type, (p.plan_id ne "") as inptd
	from mbsf&yr. as m left join plan_char_&yr._extract as p
	on m.contract_id=p.contract_id and m.plan_id=p.plan_id;
quit;

* Checks;
proc freq data=mbsfsnp&yr.;
	table inptd;
run;

data mbsfsnp&yr._1;
	set mbsfsnp&yr.;
	if snp_type not in("","0") then snp=1;
run;

proc means data=mbsfsnp&yr._1 noprint nway;
	class bene_id;
	output out=benesnp&yr. (drop=_type_ rename=(_freq_=totalmo)) sum(snp)=snpmo;
run;

data benesnp&yr.;
	set benesnp&yr.;
	allsnp&yr.=(snpmo=totalmo);
	anysnp&yr.=(snpmo>0);
	drop snpmo totalmo;
run;

%mend;

%snp;

proc print data=benesnp2015 noobs;
run;
