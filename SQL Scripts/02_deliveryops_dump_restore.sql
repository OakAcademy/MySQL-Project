/* =====================================================================
   DELIVERYOPS - MOVE THE DATABASE FROM LOCAL TO THE SERVER
   ---------------------------------------------------------------------
   Steps
     1. Dump     : on the local computer (MySQL Server 8.0), Windows cmd
     2. Copy     : copy the dump file to the server, into C:\Dump
     3. Restore  : on the server (MySQL Server 8.4), Windows cmd

   These are Windows command line (cmd) commands, not SQL. They are
   written as comments; copy them into cmd.
   Passwords are never written in this file; mysql asks for them.

   The dump file made in step 1 is included in the project files:
     SQL Scripts\DeliveryOps_DUMP\deliveryops_dump.sql
     (about 665 MB, created on 23 Oct 2026)
   To restore it on any computer, run only step 3 with the path of this
   file, e.g.
     mysql -u root -p < "C:\OAK\Project Files\SQL Scripts\DeliveryOps_DUMP\deliveryops_dump.sql"
   ===================================================================== */


/* =====================================================================
   STEP 1. DUMP - ON THE LOCAL COMPUTER
   ---------------------------------------------------------------------
   Open cmd and go to the MySQL bin folder:

   cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"

   Dump the database into one file (create C:\DeliveryOps_DUMP first):

   mysqldump -u root -p --single-transaction --routines --triggers --events --databases deliveryops > "C:\DeliveryOps_DUMP\deliveryops_dump.sql"

   The password is asked. Nothing is shown while you type; this is normal.

   What the options do
     --single-transaction   consistent copy of the InnoDB tables without
                            locking them
     --routines --triggers --events
                            also copy procedures, functions, triggers and
                            events, if there are any
     --databases deliveryops
                            writes CREATE DATABASE and USE deliveryops into
                            the file, so the restore creates the database
                            by itself
   ===================================================================== */


/* =====================================================================
   STEP 2. COPY THE FILE TO THE SERVER
   ---------------------------------------------------------------------
   Copy  C:\DeliveryOps_DUMP\deliveryops_dump.sql  (local)
   to    C:\Dump\deliveryops_dump.sql             (server)
   ===================================================================== */


/* =====================================================================
   STEP 3. RESTORE - ON THE SERVER
   ---------------------------------------------------------------------
   Open cmd on the server and go to the MySQL bin folder:

   cd "C:\Program Files\MySQL\MySQL Server 8.4\bin"

   Load the dump file:

   mysql -u root -p < "C:\Dump\deliveryops_dump.sql"

   The password is asked. When the prompt comes back with no message,
   the restore is complete (shipmt takes several minutes).
   ===================================================================== */
