/* jenner-check bundle: exercises macros/fdx_expand_alert_network.sas from
   ghas-results/sas-aml-cdd-accelerator unmodified (copied byte-for-byte below). This is the
   AML alert-network consolidation macro: given a table of (alert_id, transaction_key) pairs,
   it self-joins repeatedly to find every alert transitively linked to every other alert
   through a shared transaction, which is exactly how the accelerator groups related alerts
   for a single investigation. We supply a small synthetic pab_alerts table (all fabricated
   IDs, not real case data) with two disjoint clusters: alerts 1001/1002/1003 all touch
   transaction key TXN-A or TXN-B and should end up fully connected, while alert 2001 shares
   no transaction key with anyone and should come back isolated. */

data work.pab_alerts;
   length alert_id 8 transaction_key $12;
   input alert_id transaction_key $;
   datalines;
1001 TXN-A
1002 TXN-A
1002 TXN-B
1003 TXN-B
2001 TXN-Z
;
run;

/* ---------------------------------------------------------------------------------
   macros/fdx_expand_alert_network.sas, copied unmodified from the repo
--------------------------------------------------------------------------------- */

/*--------------------------------------------------------------------------------------------------------------------
/ Copyright © 2022, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.
/ SPDX-License-Identifier: Apache-2.0
/
/ PROGRAMMER   : Kristen Moody (kristen.moody@sas.com)
/ PURPOSE      : Add files to SAS Visual Investigator object
/--------------------------------------------------------------------------------------------------------------------*/

%macro fdx_expand_alert_network(max_iter=10,in_ds=work.pab_alerts,out_ds=work.alert_network_exp);
/*create initial 1st level network dataset*/
proc sql;
create table prev as
select distinct
	l.alert_id as l_alert_id,
	r.alert_id as r_alert_id
from &in_ds. l
inner join &in_ds. r
	on l.transaction_key=r.transaction_key
;
quit;

/*loop through expansion until record count does not change, or max_iter is reached*/
%do i=1 %to &max_iter;
%put NOTE: iteration &i.;
/*get count from previous iteration*/
proc sql noprint; select count(*) into :prev_count from work.prev; quit;

/*expand alert network*/
proc sql;
create table current as
select
     l.l_alert_id,
     case
           when r.r_alert_id is null
                then l.r_alert_id
           else r.r_alert_id
       end as r_alert_id
from prev r
inner join prev l
     on r.l_alert_id = l.r_alert_id
;
quit;

/*append expansion to previous iteration*/
proc append base=work.prev data=work.current force;
run;

/*dedup*/
proc sort data=work.prev nodup;
by l_alert_id r_alert_id;
run;

/*get count from current iteration*/
proc sql noprint; select count(*) into :current_count from work.prev; quit;

/*if count from current iteration = count from previous iteration then we are done expanding*/
%if &current_count = &prev_count %then %GOTO EXIT;

%end;

%EXIT:

/*output final dataset*/

proc sql;
create table &out_ds as
select
     l_alert_id,
     r_alert_id
from prev
;quit;

proc datasets nolist;
delete prev current;
run;

%mend;

%fdx_expand_alert_network(max_iter=10, in_ds=work.pab_alerts, out_ds=work.alert_network_exp);

proc sort data=work.alert_network_exp;
   by l_alert_id r_alert_id;
run;

proc print data=work.alert_network_exp noobs;
   title "Expanded alert network (fdx_expand_alert_network)";
run;
