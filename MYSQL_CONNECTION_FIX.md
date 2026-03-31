# 🔧 SmartAgriHub - MySQL Connection Troubleshooting

## ❌ Error: "Access denied for user 'root'@'localhost'"

This means MySQL credentials are incorrect or MySQL isn't properly set up.

---

## ✅ SOLUTION: 5-Step Fix

### Step 1: Check if MySQL is Running

**Windows:**
```powershell
# In PowerShell as Administrator
Get-Service | grep MySQL

# If not running, start it:
Start-Service MySQL
# or
Start-Service MySQL80

# Check status:
Get-Service MySQL
```

**Alternative - Check in Services:**
1. Press `Win + R`
2. Type: `services.msc`
3. Look for "MySQL" or "MySQL80"
4. Right-click → Start (if stopped)

### Step 2: Find Your Actual MySQL Credentials

Open **MySQL Command Line Client** or **MySQL Workbench**:

```bash
# Try connecting with different passwords
mysql -u root -p
# Enter password when prompted (press Enter if no password)

# If that doesn't work, try:
mysql -u root
# (without password flag)
```

**Note:** The default MySQL password might be:
- ✅ **No password** (just press Enter)
- ✅ `root`
- ✅ `password`
- ✅ Check your MySQL installation notes

### Step 3: Verify `smartagrihub` Database Exists

Once connected to MySQL:

```sql
-- Check databases
SHOW DATABASES;

-- If smartagrihub doesn't exist, create it:
CREATE DATABASE smartagrihub;

-- Verify it's there:
SHOW DATABASES | grep smartagrihub;

-- Exit
EXIT;
```

### Step 4: Update `db.py` with Your Credentials

Edit `D:\Course Projects\DBMS cp\SmartAgriHub\db.py`:

```python
DB_CONFIG = {
    'host':     'localhost',
    'user':     'root',              # ← Your MySQL username (usually 'root')
    'password': '[YOUR_PASSWORD]',   # ← CHANGE THIS to your actual password
    'database': 'smartagrihub',
    'port':     3306,
    'autocommit': True,
}
```

**Common Password Scenarios:**

```python
# No password (most common for local dev)
'password': '',

# Password is 'root'
'password': 'root',

# Password is 'password'
'password': 'password',

# Other password (check during MySQL installation)
'password': 'your_actual_password',
```

### Step 5: Test Connection

Run this test script:

```bash
# Create this file: test_db.py
python -c "
from db import get_connection
try:
    conn = get_connection()
    print('✅ MySQL Connection SUCCESS!')
    print(f'Connected to: {conn.get_server_info()}')
    conn.close()
except Exception as e:
    print(f'❌ Connection FAILED: {e}')
"
```

**Expected Output:**
```
✅ MySQL Connection SUCCESS!
Connected to: 8.0.XX (or your version)
```

---

## 🎯 Most Likely Solution

**For most Windows installations, MySQL has NO PASSWORD by default:**

Change `db.py` line 22 from:
```python
'password': 'root',
```

to:
```python
'password': '',
```

Then try running Flask again.

---

## 🔍 Diagnostic Commands

### Check MySQL Service Status (Windows)

```powershell
# Check if MySQL is running
sc query MySQL

# or

wmic service where name="MySQL" get state
```

### Find MySQL Installation

```powershell
# Find MySQL directory (if installed)
Get-ChildItem -Path "C:\Program Files" -Filter "*MySQL*" -Directory

# Common paths:
# C:\Program Files\MySQL\MySQL Server 8.0
# C:\Program Files (x86)\MySQL\MySQL Server 5.7
```

### Connect to MySQL Manually (PowerShell)

```powershell
# If MySQL Workbench is installed
"C:\Program Files\MySQL\MySQL Workbench 8.0\MySQLWorkbench.exe"

# Or use command line
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"
mysql -u root -p
# (enter password or press Enter if no password)
```

---

## 📋 Credentials Verification Checklist

- [ ] MySQL Service is **running**
- [ ] Database name is **smartagrihub**
- [ ] Username is correct (usually **root**)
- [ ] Password is correct (check below)
- [ ] Port is **3306** (default)

### Password Options (Try These In Order)

1. **Empty password** - Most common!
   ```python
   'password': '',
   ```

2. **Set to 'root'** - If you created user during setup
   ```python
   'password': 'root',
   ```

3. **Check Your Installation Logs**
   - MySQL installation created a temporary password
   - Check email or installation wizard notes

---

## 🆘 If Still Not Working

### Option A: Reset MySQL Root Password

**Windows Command Line (Administrator):**

```batch
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"

# Stop MySQL
mysqld --remove MySQL80

# Remove mysqld-auto.cnf (resets grants)
del "C:\ProgramData\MySQL\MySQL Server 8.0\mysqld-auto.cnf"

# Start MySQL again (will have no password)
mysqld --install MySQL80
net start MySQL80
```

Then connect with no password:
```python
'password': '',
```

### Option B: Reinstall MySQL

If credentials are lost:
1. Uninstall MySQL
2. Delete `C:\ProgramData\MySQL`
3. Reinstall MySQL
4. During setup, set clear password (like `admin123`)
5. Update `db.py` with that password

### Option C: Use the Database Schema Setup

If database doesn't exist, recreate it:

```bash
# From project folder
mysql -u root -p < database/schema.sql
# (enter password when prompted)
```

---

## ✅ Final Steps

Once MySQL is connected:

```bash
# 1. Test connection in Python
python -c "from db import get_connection; conn = get_connection(); print('✅ Connected!'); conn.close()"

# 2. Start Flask app
python app.py

# 3. Open browser
# http://localhost:5000
```

---

## 📞 Quick Reference: MySQL Default Passwords

| Installation Type | Default Username | Default Password |
|------------------|------------------|-----------------|
| Windows Installer | root | (empty) |
| MySQL Workbench | root | (set during install) |
| Docker Container | root | (environment variable) |
| Linux Package | root | (no password) |

---

**Most Common Fix:** Change password to empty string `''`

If that doesn't work → Stop MySQL → Start MySQL → Try again
