/* ===============================================================
   00-create-database.sql
   E-Commerce Database — Multi-Layered Design
   Database name follows student ID convention.

   Usage:
     1. Run this script to create the database (idempotent — drops if exists).
     2. Then run 01..06 in order, OR run 99-full-script.sql for everything.
   =============================================================== */

USE master;
GO

IF DB_ID('ilkerefeipek_20232425024') IS NOT NULL
BEGIN
    ALTER DATABASE [ilkerefeipek_20232425024] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [ilkerefeipek_20232425024];
END
GO

CREATE DATABASE [ilkerefeipek_20232425024];
GO

ALTER DATABASE [ilkerefeipek_20232425024] SET RECOVERY SIMPLE;
ALTER DATABASE [ilkerefeipek_20232425024] COLLATE Turkish_CI_AS;
GO

USE [ilkerefeipek_20232425024];
GO
