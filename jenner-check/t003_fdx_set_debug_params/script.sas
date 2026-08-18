/* jenner-check bundle: exercises macros/fdx_set_debug_params.sas from
   ghas-results/sas-aml-cdd-accelerator unmodified (copied byte-for-byte below). This is
   the batch framework's debug-level toggle -- every job in the accelerator can be run with
   -d DEBUG_MACRO or -d DEBUG_ALL (see bin/jobexec.sh) and this macro turns that flag into
   the matching OPTIONS statement (mprint/symbolgen/source tracing, or the full SAS trace +
   timing set). We drive all three branches (DEBUG_MACRO, DEBUG_ALL, and the default
   DEBUG_PERF branch) and run a trivial DATA step after each so the option change has an
   observable effect in the log. */

/* ---------------------------------------------------------------------------------
   macros/fdx_set_debug_params.sas, copied unmodified from the repo
--------------------------------------------------------------------------------- */

/*--------------------------------------------------------------------------------------------------------------------
/ Copyright © 2022, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.
/ SPDX-License-Identifier: Apache-2.0
/
/ PROGRAMMER   : Nick Newbill (nick.newbill@sas.com)
/ PURPOSE      : Toggle debug threashold
/ DESCRIPTION  : Sets various options based on input for debugging purposes
/--------------------------------------------------------------------------------------------------------------------
/ PARAMETERS USAGE
/--------------------------------------------------------------------------------------------------------------------
/ NAME                DESCRIPTION
/--------------------------------------------------------------------------------------------------------------------
/ DEBUG_MACRO         Options: mprint mprintnest symbolgen source source2 notes
/ DEBUG_ALL           Options: mprint mprintnest symbolgen source source2 notes fullstimer stimer sastrace=',,,sa' msglevel=i
/--------------------------------------------------------------------------------------------------------------------
/ EXAMPLE:   %fdx_set_debug_params;
/--------------------------------------------------------------------------------------------------------------------*/

%macro fdx_set_debug_params();

%if &debug_parm. eq DEBUG_MACRO %then %do;
	options mprint mprintnest symbolgen source source2 notes;
%end;
%else %if &debug_parm. eq DEBUG_ALL %then %do;
	options mprint mprintnest symbolgen source source2 notes fullstimer stimer sastrace=',,,sa' msglevel=i;
%end;
%else %do; /* default to DEBUG_PERF */
	options source notes fullstimer stimer sastrace=',,,sa' msglevel=i;
%end;

%mend;

/* --- branch 1: DEBUG_MACRO --- */
%let debug_parm = DEBUG_MACRO;
%fdx_set_debug_params();
%put NOTE: >>> after DEBUG_MACRO, debug_parm=&debug_parm;
data work.probe1;
   marker = "debug_macro_branch";
   output;
run;

/* --- branch 2: DEBUG_ALL --- */
options nosource nosource2 nomprint nomprintnest nosymbolgen nostimer nofullstimer;
%let debug_parm = DEBUG_ALL;
%fdx_set_debug_params();
%put NOTE: >>> after DEBUG_ALL, debug_parm=&debug_parm;
data work.probe2;
   marker = "debug_all_branch";
   output;
run;

/* --- branch 3: default (DEBUG_PERF) --- */
options nosource nosource2 nomprint nomprintnest nosymbolgen nostimer nofullstimer;
%let debug_parm = ANYTHING_ELSE;
%fdx_set_debug_params();
%put NOTE: >>> after default branch, debug_parm=&debug_parm;
data work.probe3;
   marker = "default_perf_branch";
   output;
run;

proc print data=work.probe1 noobs; run;
proc print data=work.probe2 noobs; run;
proc print data=work.probe3 noobs; run;
