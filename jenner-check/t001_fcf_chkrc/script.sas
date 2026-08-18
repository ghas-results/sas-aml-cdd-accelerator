/* jenner-check bundle: exercises macros/fcf_chkrc.sas from
   ghas-results/sas-aml-cdd-accelerator unmodified (copied byte-for-byte below). fcf_chkrc
   is the return-code sentinel the AML/CDD batch framework calls after every PROC SQL step
   (fscprocess.sas, fscProcessReporting.sas, etc.) to decide whether to keep going or abort
   the job. We drive it through both branches: a clean PROC SQL step (bat_abort should come
   back N) and a step against a table that does not exist (bat_abort should come back Y). */

/* ---------------------------------------------------------------------------------
   macros/fcf_chkrc.sas, copied unmodified from the repo
--------------------------------------------------------------------------------- */

/*--------------------------------------------------------------------------------------------------------------------
/ Copyright © 2022, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.
/ SPDX-License-Identifier: Apache-2.0
/
/ PURPOSE      : Check Return Code
/ DESCRIPTION  : Check for an abnormal return code
/                Outputs - Global macro variable bat_abort set to Y or N
/--------------------------------------------------------------------------------------------------------------------
/ EXAMPLE: %fcf_chkrc;
/--------------------------------------------------------------------------------------------------------------------*/

%macro fcf_chkrc;

   %put NOTE: {START: fcf_chkrc};

   %local bat_err;
   %global bat_abort;
   %global bat_errMsg;
   %let bat_errmsg=;
   %let bat_err=0;
   %let bat_abort=N;

   %if &syserr eq 3 or &syserr gt 4 %then %do;
     %put SYSERR: &syserr;
     %let bat_errMsg=%sysfunc(sysmsg());
     %if %length(&bat_errMsg) le 0 %then
       %let bat_errMsg=&bat_abort syserr=&syserr;
     %let bat_err=&syserr;
   %end;

   %if %symexist(sysrc) %then %do;  /* from local sql */
     %if (&bat_err eq 4 or &bat_err lt 3) %then %do;
       %if &sysrc gt 4 %then %do;
         %let bat_err=&sysrc;
         %let bat_errMsg=%sysfunc(sysmsg());
       %end;
     %end;
     %if &sysrc gt 4 %then %put ERROR: SYSRC: &sysrc SYSMSG: %sysfunc(sysmsg());
   %end;

   %if %symexist(sqlrc) %then %do;  /* from local sql */
	 %if (&bat_err eq 4 or &bat_err lt 3) %then %do;
	   %if &sqlrc gt 4 %then %do;
         %let bat_err=&sqlrc;
         %let bat_errMsg=%superq(syserrortext);
       %end;
     %end;
     %if &sqlrc gt 4 %then %put ERROR: SQLRC: &sqlrc SYSERRORTEXT: %superq(syserrortext);
   %end;

   %if %symexist(sysdbrc) %then %do;  /* from db update */
     %if (&bat_err eq 4 or &bat_err lt 3) %then %do;
       %if &sysdbrc gt 4 %then %do;
         %let bat_err=&sysdbrc;
         %let bat_errMsg=&sysdbmsg;
       %end;
     %end;
     %if &sysdbrc gt 4 %then %put ERROR: SYSDBRC: &sysdbrc SYSDBMSG: &sysdbmsg;
   %end;

   %if %symexist(sqlxrc) %then %do;  /* from sql passthrough */
     %if (&bat_err eq 4 or &bat_err lt 3) %then %do;
       %if &sqlxrc gt 4 %then %do;
         %let bat_err=&sqlxrc;
         %let bat_errMsg=&sqlxmsg;
       %end;
     %end;
     %if &sqlxrc gt 4 %then %put ERROR: SQLXRC: &sqlxrc SQLXMSG: &sqlxmsg;
   %end;

   %if &bat_err eq 3 or &bat_err gt 4 %then %do;
     %put ERROR: Aborting job.;
     %put &bat_errMsg;
     %let bat_abort=Y;
   %end;
   %else %if &sysrc ne 0 %then %do;
     %let bat_errMsg=%sysfunc(sysmsg());

     %if %length(&bat_errMsg) le 0 %then
       %let bat_errMsg=&bat_abort sysrc=&sysrc;
     %let bat_err=&sysrc;

     %put ERROR: Aborting job.;
     %put NOTE: &bat_errMsg;
     %let bat_abort=Y;
   %end;

   %put NOTE: {END: fcf_chkrc};

%mend fcf_chkrc;

/* --- step 1: a PROC SQL step that succeeds cleanly --- */
proc sql noprint;
create table work.ok_check as
select 1 as flag;
quit;

%fcf_chkrc;
%put NOTE: >>> after clean step, bat_abort=&bat_abort;

/* --- step 2: a PROC SQL step against a table that does not exist --- */
proc sql noprint;
select count(*) into :missing_count
from work.does_not_exist_table;
quit;

%fcf_chkrc;
%put NOTE: >>> after failing step, bat_abort=&bat_abort;
%put NOTE: >>> bat_errMsg=&bat_errMsg;
