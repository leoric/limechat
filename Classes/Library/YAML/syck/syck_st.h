/* This is a public domain general purpose hash table package written by Peter Moore @ UCB. */

/* @(#) st.h 5.1 89/12/14 */

#ifndef ST_INCLUDED

#define ST_INCLUDED

#include <stdint.h>

typedef intptr_t st_data_t;
#define ST_DATA_T_DEFINED 1

typedef struct st_table st_table;
typedef int (*st_compare_func)(st_data_t, st_data_t);
typedef int (*st_hash_func)(st_data_t);
typedef int (*st_foreach_func)(st_data_t, st_data_t, st_data_t);

struct st_hash_type {
    st_compare_func compare;
    st_hash_func hash;
};

struct st_table {
    struct st_hash_type *type;
    int num_bins;
    int num_entries;
    struct st_table_entry **bins;
};

#define st_is_member(table,key) st_lookup(table,key,(st_data_t *)0)

enum st_retval {ST_CONTINUE, ST_STOP, ST_DELETE};

st_table *st_init_table(struct st_hash_type *type);
st_table *st_init_table_with_size(struct st_hash_type *type, int size);
st_table *st_init_numtable(void);
st_table *st_init_numtable_with_size(int size);
st_table *st_init_strtable(void);
st_table *st_init_strtable_with_size(int size);
int st_delete(st_table *table, st_data_t *key, st_data_t *value);
int st_delete_safe(st_table *table, st_data_t *key, st_data_t *value, st_data_t never);
int st_insert(st_table *table, st_data_t key, st_data_t value);
int st_lookup(st_table *table, st_data_t key, st_data_t *value);
void st_foreach(st_table *table, st_foreach_func func, st_data_t arg);
void st_add_direct(st_table *table, st_data_t key, st_data_t value);
void st_free_table(st_table *table);
void st_cleanup_safe(st_table *table, st_data_t never);
st_table *st_copy(st_table *old_table);

#define ST_NUMCMP	((st_compare_func)0)
#define ST_NUMHASH	((st_hash_func)-2)

#define st_numcmp	ST_NUMCMP
#define st_numhash	ST_NUMHASH

int st_strhash(st_data_t string);

#endif /* ST_INCLUDED */
