/* jenner-check bundle: exercises macros/fdx_dump_ds_record_to_comment.sas from
   ghas-results/sas-aml-cdd-accelerator unmodified (copied byte-for-byte below). The macro
   takes a one-record SAS dataset and transposes it into a single HTML string
   (COMMENT_TXT) meant to be posted as a readable field-by-field comment on a case in
   SAS Visual Investigator (normally handed off to %fdx_add_comment.sas, which needs a
   live server, so we stop at the string this macro itself produces). We feed it one
   fabricated case-summary record — an invented alert id, disposition and score, not real
   case data — matching the shape the accelerator's alert-review programs would pass in. */

data work.hist_case_data;
   length case_id $10 disposition $12 investigator $20;
   case_id = "CASE-00042";
   disposition = "ESCALATED";
   investigator = "J. Rivera";
   risk_score = 742;
   alert_count = 3;
   output;
run;

/* ---------------------------------------------------------------------------------
   macros/fdx_dump_ds_record_to_comment.sas, copied unmodified from the repo
--------------------------------------------------------------------------------- */

/*--------------------------------------------------------------------------------------------------------------------
/ Copyright © 2022, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.
/ SPDX-License-Identifier: Apache-2.0
/
/ PROGRAMMER   : Pete Ferrera (pete.ferrera@sas.com)
/ PURPOSE      : Transpose ds and dump to a single text field
/ DESCRIPTION  : This macro takes a SAS dataset and transposes it into a dataset containing a single
/                character field titled COMMENT_TXT. The contents of the string field can then be
/                fed to the %fdx_add_comment.sas macro to add an HTML formatted table as a comment to a
/                VI object. Users can also provide a title for the table that will appear in the comment.
/--------------------------------------------------------------------------------------------------------------------
/ PARAMETERS USAGE
/--------------------------------------------------------------------------------------------------------------------
/ NAME                DESCRIPTION
/--------------------------------------------------------------------------------------------------------------------
/ in_ds               id of the object to add comment
/ out_ds              type of the object for &object_id
/ tbl_title           message to post in the comment
/--------------------------------------------------------------------------------------------------------------------
/ EXAMPLE: %fdx_dump_ds_record_to_comment(in_ds=hist_case_data,
/                                         out_ds=case_comment,
/                                         tbl_title=%str(Data for Historical Case XXXXXX)
/                                         );
/--------------------------------------------------------------------------------------------------------------------*/

%macro fdx_dump_ds_record_to_comment(in_ds=,out_ds=,tbl_title=Data for &in_ds);
proc contents noprint data=&in_ds out=&in_ds.md2;run;
proc sql noprint;
select name into :columns separated by ' ' from &in_ds.md2
;
quit;

%put NOTE:columns is &columns;

proc transpose data=&in_ds out=&in_ds.trn ;
;
/*by case_rk;*/
var &columns;
run;

data _null_;
set &in_ds.trn ;
put _all_;
run;

data &out_ds (keep=comment_txt);
set &in_ds.trn end=last;
length comment_txt $32760;
retain comment_txt;
value=strip(value);
if _n_=1 then do;
	comment_txt="<h1>&tbl_title</h1><table><tr><th>Field</th><th>Value</th></tr>";
end;
comment_txt=strip(comment_txt)||'<tr><td><span style="color:#0378cd">'||strip(_NAME_)||"</td><td>"||strip(col1)||"</td></tr>";
if last then do;
	comment_txt=strip(comment_txt)||"</table>";
	output;
end;
run;
%mend;

%fdx_dump_ds_record_to_comment(in_ds=work.hist_case_data,
                                out_ds=work.case_comment,
                                tbl_title=%str(Data for Case CASE-00042));

proc print data=work.case_comment noobs;
   title "HTML comment string produced by fdx_dump_ds_record_to_comment";
run;
