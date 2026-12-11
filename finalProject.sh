#!/bin/bash

DB_ROOT="$(cd "$(dirname "$0")" && pwd)/databases"
mkdir -p "$DB_ROOT"
SEP=":"
CURRENT_DB=""

# ---------------- GUI Helper Functions ----------------

have_zenity() {
    command -v zenity >/dev/null 2>&1 || {
        echo "Error: 'zenity' is not installed. Install it via: sudo apt install zenity"
        exit 1
    }
}

gui_info() {
    zenity --info --title="DBMS" --text="$1" 2>/dev/null
}

gui_error() {
    zenity --error --title="DBMS Error" --text="$1" 2>/dev/null
}

gui_confirm() {
    zenity --question --title="Confirm" --text="$1" 2>/dev/null
}

gui_show_rows() {
    local title="$1"
    local args=(--list --title="$title" --width=650 --height=350)
    local cname
    while IFS=: read -r cname _; do
        args+=(--column="$cname")
    done < "$META"

    local rows=() line fields
    while IFS= read -r line; do
        [[ -z $line ]] && continue
        IFS=: read -ra fields <<< "$line"
        rows+=("${fields[@]}")
    done

    zenity "${args[@]}" "${rows[@]}" 2>/dev/null
}

# ---------------- Validation & Helpers ----------------

valid_name() {
    [[ $1 =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || {
        gui_error "Invalid name (use letters, digits, _ ; not starting with a digit)."
        return 1
    }
}

valid_value() {
    local v="$1" t="$2"
    [[ -z $v ]] && { gui_error "Value cannot be empty."; return 1; }
    [[ $v == *"$SEP"* ]] && { gui_error "Value cannot contain '$SEP'."; return 1; }
    [[ $t == int && ! $v =~ ^-?[0-9]+$ ]] && { gui_error "Value must be an integer."; return 1; }
    return 0
}

pick_table() {
    local tables=() f
    for f in *.meta; do
        [[ -e $f ]] && tables+=("${f%.meta}")
    done
    if ((${#tables[@]} == 0)); then
        gui_info "No tables in '$CURRENT_DB'."
        return 1
    fi

    TABLE=$(zenity --list --title="Select Table ($CURRENT_DB)" \
        --column="Table Name" "${tables[@]}" 2>/dev/null)
    [[ -z $TABLE ]] && return 1

    META="$TABLE.meta"
    DATA="$TABLE.data"
    [[ -f $META ]] || { gui_error "Table '$TABLE' does not exist."; return 1; }
}

pick_column() {
    local cols=() cname
    while IFS=: read -r cname _; do
        cols+=("$cname")
    done < "$META"

    COL_NAME=$(zenity --list --title="Select Column ($TABLE)" \
        --column="Column Name" "${cols[@]}" 2>/dev/null)
    [[ -z $COL_NAME ]] && return 1

    COL_IDX=$(awk -F: -v n="$COL_NAME" '$1==n {print NR}' "$META")
    [[ -z $COL_IDX ]] && { gui_error "No such column."; return 1; }
    COL_TYPE=$(sed -n "${COL_IDX}p" "$META" | cut -d: -f2)
}

is_pk() {
    [[ $(sed -n "${1}p" "$META" | cut -d: -f3) == pk ]]
}

value_exists() {
    V="$1" awk -F: -v c="$2" 'ENVIRON["V"]==$c {found=1} END{exit !found}' "$DATA"
}

# ---------------- Database Operations ----------------

create_db() {
    local name
    name=$(zenity --entry --title="Create Database" --text="Enter database name:" 2>/dev/null) || return
    valid_name "$name" || return
    [[ -d $DB_ROOT/$name ]] && { gui_error "Database already exists."; return; }
    mkdir "$DB_ROOT/$name" && gui_info "Database '$name' created."
}

list_dbs() {
    local dbs=() d
    for d in "$DB_ROOT"/*/; do
        [[ -d $d ]] && dbs+=("$(basename "$d")")
    done
    if ((${#dbs[@]} == 0)); then
        gui_info "(no databases)"
    else
        zenity --list --title="Databases" --column="Database Name" "${dbs[@]}" 2>/dev/null
    fi
}

drop_db() {
    local dbs=() d
    for d in "$DB_ROOT"/*/; do
        [[ -d $d ]] && dbs+=("$(basename "$d")")
    done
    if ((${#dbs[@]} == 0)); then
        gui_info "(no databases)"
        return
    fi

    local name
    name=$(zenity --list --title="Drop Database" --column="Database Name" "${dbs[@]}" 2>/dev/null) || return
    [[ -z $name ]] && return
    if gui_confirm "Really drop '$name' and all its tables?"; then
        rm -rf "$DB_ROOT/$name"
        gui_info "Database '$name' dropped."
    fi
}

# ---------------- Table Operations ----------------

create_table() {
    local tbl n_str n
    tbl=$(zenity --entry --title="Create Table" --text="Enter table name:" 2>/dev/null) || return
    valid_name "$tbl" || return
    [[ -f "$tbl.meta" ]] && { gui_error "Table already exists."; return; }

    n_str=$(zenity --entry --title="Create Table" --text="Number of columns:" 2>/dev/null) || return
    [[ $n_str =~ ^[1-9][0-9]*$ ]] || { gui_error "Enter a positive number."; return; }
    n="$n_str"

    local meta="" has_pk=no names=" " i cname ctype pk
    for ((i=1; i<=n; i++)); do
        cname=$(zenity --entry --title="Column $i of $n" --text="Column $i name:" 2>/dev/null) || return
        valid_name "$cname" || return
        [[ $names == *" $cname "* ]] && { gui_error "Duplicate column name."; return; }
        names+="$cname "

        ctype=$(zenity --list --title="Datatype for '$cname'" \
            --column="Datatype" "int" "string" 2>/dev/null) || return
        [[ -z $ctype ]] && return

        pk=no
        if [[ $has_pk == no ]]; then
            if gui_confirm "Is '$cname' the primary key?"; then
                pk=pk
                has_pk=yes
            fi
        fi

        meta+="$cname:$ctype:$pk"$'\n'
    done

    printf "%s" "$meta" > "$tbl.meta"
    : > "$tbl.data"
    gui_info "Table '$tbl' created."
}

list_tables() {
    local tables=() f
    for f in *.meta; do
        [[ -e $f ]] && tables+=("${f%.meta}")
    done
    if ((${#tables[@]} == 0)); then
        gui_info "(no tables)"
    else
        zenity --list --title="Tables in $CURRENT_DB" --column="Table Name" "${tables[@]}" 2>/dev/null
    fi
}

drop_table() {
    pick_table || return
    if gui_confirm "Really drop '$TABLE'?"; then
        rm -f "$META" "$DATA"
        gui_info "Table '$TABLE' dropped."
    fi
}

insert_into_table() {
    pick_table || return
    local row="" idx=0 name type pk val
    while IFS=: read -u3 name type pk; do
        ((idx++))
        while true; do
            val=$(zenity --entry --title="Insert into $TABLE" \
                --text="$name ($type${pk:+, $pk}):" 2>/dev/null) || return
            valid_value "$val" "$type" || continue
            if [[ $pk == pk ]] && value_exists "$val" "$idx"; then
                gui_error "Primary key '$val' already exists."
                continue
            fi
            break
        done
        row+="$val$SEP"
    done 3< "$META"

    echo "${row%$SEP}" >> "$DATA"
    gui_info "Row inserted."
}

select_from_table() {
    pick_table || return
    local mode
    mode=$(zenity --list --title="Select From $TABLE" --column="Option" \
        "All rows" "Rows where column = value" 2>/dev/null) || return
    [[ -z $mode ]] && return

    if [[ $mode == "All rows" ]]; then
        gui_show_rows "$TABLE - All Rows" < "$DATA"
    else
        pick_column || return
        local val
        val=$(zenity --entry --title="Filter" --text="Where $COL_NAME =" 2>/dev/null) || return
        V="$val" awk -F: -v c="$COL_IDX" 'ENVIRON["V"]==$c' "$DATA" | gui_show_rows "$TABLE ($COL_NAME = $val)"
    fi
}

delete_from_table() {
    pick_table || return
    pick_column || return
    local val
    val=$(zenity --entry --title="Delete Rows" --text="Delete rows where $COL_NAME =" 2>/dev/null) || return

    local before after
    before=$(wc -l < "$DATA")
    V="$val" awk -F: -v c="$COL_IDX" 'ENVIRON["V"]!=$c' "$DATA" > "$DATA.tmp" && mv "$DATA.tmp" "$DATA"
    after=$(wc -l < "$DATA")
    gui_info "$((before - after)) row(s) deleted."
}

update_table() {
    pick_table || return
    pick_column || return
    local wcol="$COL_IDX" wname="$COL_NAME" wval
    wval=$(zenity --entry --title="Update Target" --text="Where $wname =" 2>/dev/null) || return

    local count
    count=$(V="$wval" awk -F: -v c="$wcol" 'ENVIRON["V"]==$c' "$DATA" | wc -l)
    ((count == 0)) && { gui_info "No matching rows."; return; }

    pick_column || return
    local nval
    nval=$(zenity --entry --title="New Value" --text="New value for $COL_NAME ($COL_TYPE):" 2>/dev/null) || return
    valid_value "$nval" "$COL_TYPE" || return

    if is_pk "$COL_IDX"; then
        ((count > 1)) && { gui_error "Cannot give the same primary key to $count rows."; return; }
        value_exists "$nval" "$COL_IDX" && { gui_error "Primary key '$nval' already exists."; return; }
    fi

    V="$wval" N="$nval" awk -F: -v OFS=: -v w="$wcol" -v s="$COL_IDX" '
        { if ($w == ENVIRON["V"]) $s = ENVIRON["N"]; print }' "$DATA" > "$DATA.tmp" && mv "$DATA.tmp" "$DATA"
    gui_info "$count row(s) updated."
}

# ---------------- Menus ----------------

table_menu() {
    while true; do
        local choice
        choice=$(zenity --list --title="Database: $CURRENT_DB" --width=450 --height=420 \
            --column="Action" \
            "Create Table" \
            "List Tables" \
            "Drop Table" \
            "Insert into Table" \
            "Select From Table" \
            "Delete From Table" \
            "Update Table" \
            "Back to Main Menu" 2>/dev/null) || { choice="Back to Main Menu"; }

        case "$choice" in
            "Create Table") create_table ;;
            "List Tables") list_tables ;;
            "Drop Table") drop_table ;;
            "Insert into Table") insert_into_table ;;
            "Select From Table") select_from_table ;;
            "Delete From Table") delete_from_table ;;
            "Update Table") update_table ;;
            "Back to Main Menu"|"")
                cd "$DB_ROOT" || exit 1
                CURRENT_DB=""
                break
                ;;
        esac
    done
}

connect_db() {
    local dbs=() d
    for d in "$DB_ROOT"/*/; do
        [[ -d $d ]] && dbs+=("$(basename "$d")")
    done
    if ((${#dbs[@]} == 0)); then
        gui_info "(no databases)"
        return
    fi

    local db
    db=$(zenity --list --title="Connect To Database" --column="Database Name" "${dbs[@]}" 2>/dev/null) || return
    [[ -z $db ]] && return
    [[ -d $DB_ROOT/$db ]] || { gui_error "Database does not exist."; return; }

    cd "$DB_ROOT/$db" || return
    CURRENT_DB="$db"
    table_menu
}

main_menu() {
    have_zenity
    cd "$DB_ROOT" || exit 1
    while true; do
        local choice
        choice=$(zenity --list --title="Main Menu - DBMS" --width=500 --height=500 \
            --column="Action" \
            "Create Database" \
            "List Databases" \
            "Connect To Database" \
            "Drop Database" \
            "Exit" 2>/dev/null) || break

        case "$choice" in
            "Create Database") create_db ;;
            "List Databases") list_dbs ;;
            "Connect To Database") connect_db ;;
            "Drop Database") drop_db ;;
            "Exit"|"") break ;;
        esac
    done
}

main_menu
