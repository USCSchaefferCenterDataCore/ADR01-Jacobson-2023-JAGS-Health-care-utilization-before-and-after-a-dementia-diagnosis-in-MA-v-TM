/*********************************************************************************************/
title1 'MA/FFS Pilot';

* Author: PF;
* Purpose: Pull Unique Inpatient Visits per month using unique bene_id, clm_thru_dt, org_npi_num;
* Input: inpatient claims 2015-2017;
* Output: monthly inpatient count;
/* Jenner bundle note: enrfpl15.ip_base_enc / enrfpl16.ip_base_enc are replaced with two
   inline DATALINES rosters of the same shape (bene_id, clm_thru_dt, org_npi) - 10
   synthetic bene_id values, made-up claim-thru dates and provider NPIs, no real
   beneficiary or claims data. The source loops 2015-2018 across four libraries; this
   bundle runs the identical PROC SQL + PROC MEANS logic for two years. */

options compress=yes nocenter ls=150 ps=200 errors=5 errorcheck=strict mprint merror
	mergenoby=warn varlenchk=warn dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

data work.ip_base_enc_15;
	length bene_id $8 org_npi $10;
	format clm_thru_dt mmddyy10.;
	input bene_id $ clm_thru_dt mmddyy10. org_npi $;
	datalines;
SYN0001 01/05/2015 1234567890
SYN0001 02/14/2015 1234567890
SYN0002 01/20/2015 9876543210
SYN0003 03/02/2015 1234567890
SYN0004 04/11/2015 5551234567
SYN0005 05/09/2015 9876543210
SYN0006 06/23/2015 1234567890
SYN0007 07/30/2015 5551234567
SYN0008 08/17/2015 9876543210
SYN0009 09/05/2015 1234567890
;
run;

data work.ip_base_enc_16;
	length bene_id $8 org_npi $10;
	format clm_thru_dt mmddyy10.;
	input bene_id $ clm_thru_dt mmddyy10. org_npi $;
	datalines;
SYN0001 01/12/2016 1234567890
SYN0002 02/25/2016 9876543210
SYN0002 03/03/2016 9876543210
SYN0003 04/18/2016 1234567890
SYN0005 05/22/2016 9876543210
SYN0006 06/06/2016 1234567890
SYN0007 07/14/2016 5551234567
SYN0010 08/29/2016 5551234567
;
run;

%macro mainpatient(byear,eyear);

proc sql;
%do year=&byear %to &eyear;
		create table work.mainpatient_&year. as
		select distinct bene_id, count(*) as ipcount, month(clm_thru_dt) as month, &year. as year
		from (select distinct bene_id, clm_thru_dt, org_npi from work.ip_base_enc_&year.)
		group by bene_id, year, month
		order by bene_id, year, month;
%end;
quit;

%mend;

%mainpatient(15,16);

data work.mainpatient1516;
	set work.mainpatient_15
	    work.mainpatient_16;
	by bene_id year month;
	year=year+2000;
run;

proc means data=work.mainpatient1516 noprint nway;
	class year month;
	var ipcount;
	output out=work.ma_ip1516 (drop=_type_ _freq_) sum()=;
run;

proc print data=work.ma_ip1516 noobs;
run;
