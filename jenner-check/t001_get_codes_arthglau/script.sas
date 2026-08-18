/*********************************************************************************************/
title1 'MA FFS Pilot';

* Author: PF;
* Purpose: Get all dx codes for arthritis and glaucoma;
* Input: CC_codes.csv;
* Output: macro for arthritis codes and glaucoma codes;
/* Jenner bundle note: the &rootpath. infile of CC_Codes.csv is replaced with an inline
   DATALINES sample of the same 4-column shape (Condition, CodeType, DxCodeLocation,
   DxCode) - published ICD9/ICD10/HCPCS condition-code metadata, no patient data. All
   DATA step and macro logic below is unchanged from the source repo. */

options compress=yes nocenter ls=150 ps=200 errors=5 mprint merror
	mergenoby=warn varlenchk=warn dkricond=error dkrocond=error msglevel=i;
/*********************************************************************************************/

options obs=max;
data cc_codes;
	informat
		Condition  $10.
		CodeType	$10.
		DxCodeLocation $8.
		DxCode $10.;
	format
		Condition $10.
		CodeType	$10.
		DxCodeLocation	$8.
		DxCode $10.;
	input
		Condition $
		CodeType $
		DxCodeLocation $
		DxCode $;
	datalines;
RAOA ICD9DX DX1 714.0
RAOA ICD9DX DX1 715.09
RAOA ICD9DX DX1 716.9
RAOA ICD10DX DX1 M0600
RAOA ICD10DX DX1 M1990
GLAUCOMA ICD9DX DX1 365.10
GLAUCOMA ICD9DX DX1 365.11
GLAUCOMA ICD9DX DX1 365.9
GLAUCOMA ICD10DX DX1 H4011
GLAUCOMA ICD10DX DX1 H409
DIABETES ICD9DX DX1 250.00
DIABETES ICD10DX DX1 E119
HYPERT ICD9DX DX1 401.9
HYPERT ICD10DX DX1 I10
RAOA HCPCS DX1 G0289
GLAUCOMA HCPCS DX1 92020
;
run;

data cc_codes1;
	set cc_codes;
	if condition in('RAOA','GLAUCOMA');
run;

proc sort data=cc_codes1; by condition codetype; run;

		data cc_codes2;
			set cc_codes1;
			by condition;
			format dxcode2 $8. allcodes $12000.;
			if first.condition then allcodes="";
			retain allcodes;
			period=index(trim(left(dxcode)),".");
			dxcode2=upcase(trim(left(compress(dxcode,"."))));
			* Adjusting to compensate for any incorrectly formatted numeric codes due to CSV format;
			if length(trim(left(dxcode2)))=4 & CodeType="ICD9DX" & period=4 then dxcode2=trim(left(dxcode2))||"0";
			if length(trim(left(dxcode2)))=3 & CodeType="ICD9DX" & period=4 then dxcode2=trim(left(dxcode2))||"00";
			if length(trim(left(dxcode2)))=3 & CodeType="ICD9DX" & period=2 then dxcode2="0"||trim(left(dxcode2))||"0";
			if length(trim(left(dxcode2)))=3 & CodeType="ICD9DX" & period=0 then dxcode2=trim(left(dxcode2))||"00";
			if length(trim(left(dxcode2)))=2 & CodeType="ICD9DX" & period=0 then dxcode2="0"||trim(left(dxcode2))||"00";
			if length(trim(left(dxcode2)))=3 & CodeType="ICD9PRCDR" & period=2 then  dxcode2="0"||trim(left(dxcode2));
			if length(trim(left(dxcode2)))=3 & CodeType="ICD9PRCDR" & period=3 then dxcode2=trim(left(dxcode2))||"0";
			if codetype="HCPCS" and dxcode ne "" then do;
				if length(dxcode2)=1 then dxcode2="0000"||dxcode2;
				if length(dxcode2)=2 then dxcode2="000"||dxcode2;
				if length(dxcode2)=3 then dxcode2="00"||dxcode2;
				if length(dxcode2)=4 then dxcode2="0"||dxcode2;
			end;
			* Creating a concatenated list of all codes by condition and code type;
			allcodes=catx('","',allcodes,dxcode2);
			if last.condition;

			if condition="GLAUCOMA" then call symput('glaucoma',compress(allcodes));
			if condition='RAOA' then call symput('arthritis',compress(allcodes));
		run;

%let glaucoma="&glaucoma.";
%let arthritis="&arthritis.";
%put(&glaucoma);
%put(&arthritis);
%let extraarth="M057A","M058A","M060A","M068A","M080A","M082A","M084A","M089A","M1909","M1919";
%let arthritis=&arthritis.,&extraarth;
%put(&arthritis);

proc print data=cc_codes2 noobs;
	var condition dxcode2 allcodes;
run;
