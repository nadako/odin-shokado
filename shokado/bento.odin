// Shokado as a whole is licensed under the following standard MIT license:
//
// ----------------------------------------------------------------------
// Copyright © 2026 Dale Weiler
//
// Permission is hereby granted, free of charge, to any person obtaining
// a copy of this software and associated documentation files (the
// "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish,
// distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to
// the following conditions:
//
// The above copyright notice and this permission notice shall be
// included in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
// MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
// IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
// CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
// TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
// SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
// ----------------------------------------------------------------------
//
// Portions of this software are derived from third-party works licensed
// under terms compatible with the above MIT license:
//
// The math library (src/lib/shokado/skd_math.c and src/lib/shokado/math/*)
// is ported from the math library of musl, Copyright © 2005-2020 Rich
// Felker, et al., and licensed under the standard MIT terms.
//
// Much of that code is
// Copyright © 1993,2004 Sun Microsystems or
// Copyright © 2017-2018 Arm Limited
// and labelled as such in comments in the individual source files. All
// have been licensed under extremely permissive terms.
//
// The half-precision arithmetic in src/lib/shokado/skd_math.c is ported
// from Berkeley SoftFloat Release 3e, Copyright © 2011-2018 The Regents
// of the University of California, and licensed under a 3-clause BSD
// license (license text in the source file).
//
// The raymarching test (test/cases/raymarch.bento) is a port of Inigo
// Quilez's "Raymarching - Primitives", Copyright © 2013 Inigo Quilez,
// and licensed under the standard MIT terms (license text in the source
// file).
package shokado

foreign import lib "shokado.lib"

LENGTH_MAX :: Length(max(u64))


// Configuration knobs for Shokado.
VERSION_MAJOR :: 0
VERSION_MINOR :: 1
VERSION_PATCH :: 1

// Memory

// Default arena chunk size in bytes. Larger allocations are a multiple of this chunk size.
ARENA_DEFAULT_CHUNK_SIZE :: 1048576

// Default scratch chunk size in bytes. Larger allocations are a multiple of this chunk size.
SCRATCH_DEFAULT_CHUNK_SIZE :: 16384

// Small buffer inline storage size. Larger buffer streams switch to the heap when out of inline
// storage.
BUFFER_CAPACITY :: 4096

// Words of storage in a SKDExcept for the state of one execution. Exception handling given by the
// host keeps its state there and can store a pointer to more in the first word.
EXCEPT_WORDS :: 32

// Minimum number of slots a table should start with.
TABLE_MINIMUM :: 16

// Ratio of slots to entries above which clearing a table frees the slots.
TABLE_SHRINK_FACTOR :: 8

// Nesting

// Deepest nesting of expressions, statements, and types in the source, of the checks sema makes
// inside one another, and of ifs and loops in a module. Deeper nesting is an error, IR images
// nested deeper are refused, and calls are not inlined where inlining would nest deeper. This limit
// is necessary to bound the stack, as the parser, sema, the verifier, passes, and the instancer
// recurse once per level. Types, nested instantiations, and the chains of 'const for' variables a
// proof follows are limited to a sixteenth of it, as their walks run inside the others or recurse
// through larger frames.
DEPTH :: 1024

// IR

// Maximum number of continue and break edges in one loop. Loops with more edges are refused. Calls
// are left in place when inlining them would go past this. This limit is necessary to bound the
// memory the verifier allocates for the edges of each loop.
IR_EDGES :: 65536

// Maximum number of scalars in one constant or in the data of one constant global. Larger ones are
// an error. This limit is necessary to bound the memory used to fold constants. The SPIR-V
// generator applies the same limit to the parts of aggregates it rebuilds for copies and selects.
CONST_LIMIT :: (1<<20)

// Maximum size, in bytes, of an array or table built, folded, or split as one value rather than
// kept in memory and filled or read with a loop. Larger sequences live in locals or constant
// globals so the IR stays proportional to the source rather than to array sizes.
VALUE_LIMIT :: 128

// Instantiation budget in instructions of generic functions. The number of instructions in the
// module is multiplied by SKD_IR_INSTANCE_GROWTH and SKD_IR_INSTANCE_BASE is added. Calls that
// would instantiate past the budget are an error. This limit is necessary to prevent exponential
// growth, as each instance can call several more.
IR_INSTANCE_GROWTH :: 4
IR_INSTANCE_BASE   :: (1<<16)

// Optimizer

// Inlining budget in units of IR size. The size of the module is multiplied by
// SKD_OPT_INLINE_GROWTH and SKD_OPT_INLINE_BASE is added. Calls that would exceed the budget are
// not inlined. This limit is necessary to prevent exponential growth, as each call inlines a
// separate clone of the callee and clones multiply at every level of the call graph. In the future,
// loop rolling will be used to bound this growth further. Calls to functions marked inline(true)
// skip the budget and stop at SKD_OPT_INLINE_CEILING units instead.
OPT_INLINE_GROWTH  :: 4
OPT_INLINE_BASE    :: (1<<21)
OPT_INLINE_CEILING :: (1<<24)

// Maximum number of leaves a struct or array is split into by scalar replacement of aggregates.
// Larger ones are left whole. This limit is necessary to keep each copy of a large aggregate from
// turning into one instruction per leaf.
OPT_SROA_LEAVES :: 64

// Growth budget for scalar replacement of aggregates, in instructions. The size of the function is
// multiplied by SKD_OPT_SROA_GROWTH and SKD_OPT_SROA_LEAVES is added. Functions that would grow
// past the budget are not split. This limit is necessary as each PHI and select of an aggregate
// becomes one instruction per leaf.
OPT_SROA_GROWTH :: 4

// Percentage of the scalars of a loaded struct or array that must be read for the load to stay
// whole. Loads that read less than this are narrowed to loads of only the parts read. This limit is
// necessary as reading nearly all of an aggregate in pieces needs more instructions than one load
// of the whole.
OPT_NARROW_SHARE :: 90

// Maximum number of instructions in both arms of an if for it to be converted into selects. Larger
// ifs stay branches. This limit is necessary as both arms of a converted if always run.
OPT_IFCONV_LIMIT :: 16

// Maximum number of instructions cloned to invert a loop, the test of the loop counted once for the
// guard and once for every continue. Larger loops keep their test at the top. This limit is
// necessary as every continue of an inverted loop gets its own clone of the test.
OPT_INVERT_LIMIT :: 256

// Maximum number of inserts an extract is folded through in one run of the fold pass. The extract
// keeps the value it reached, so the next run goes on from there. This limit is necessary as every
// extract of a long chain of inserts would otherwise walk the whole chain.
OPT_FOLD_DEPTH :: 64

// Generators

// Most ranges of a domain tested or chosen between one at a time by member and rank. Domains with
// more ranges are searched in halves through constant tables of their ranges instead.
LOWER_SEARCH :: 8

// Maximum number of outputs of an entry point in SPIR-V. Entry points with more outputs fail. This
// limit is necessary to keep the output variables in a fixed array.
SPIRV_OUTPUT_LIMIT :: 16

// VM

// Largest live stack, in bytes, copied at loop back-edges to find loops that can never end, where
// the stack and back-edge repeat with nothing stored outside the stack in between. Loops with
// larger stacks are stopped only by the step limit. This limit is necessary to bound the copy, as
// it is made into a fixed buffer.
VM_SNAPSHOT :: 4096

// Formatting

// Maximum padding width in a format such as '{:>8}'. Wider is a malformed format. This limit is
// necessary to keep the width from overflowing while it is parsed.
FMT_WIDTH_LIMIT :: 9999

// Bits in each word of a bitset, 64 or 32. 32 is faster on 32-bit systems and on targets such as
// WebAssembly where 64-bit operations are slower.
BITSET_WORD_SIZE :: 64

// Bits in each limb of a big integer, 64 or 32. 32 is faster on 32-bit systems and on targets such
// as WebAssembly where 64-bit operations are slower.
BIGINT_WORD_SIZE :: 64

// Configuration knobs for Bento.

// Number of tokens the parser reads from the lexer at a time.
BTO_PARSE_TOKENS :: 64

// Maximum number of overloads allowed in one scope, including those brought in with 'using'. More
// overloads than this is an error. This limit is necessary to prevent quadratic behavior as each
// call is matched against every overload.
BTO_SEMA_OVERLOAD_LIMIT :: 255

// Number of steps of a path compared when checking that references given to one call don't
// overlap and that each sampler samples or compares but not both. Steps past this are ignored,
// which can refuse references that don't overlap but never accepts ones that do, and never takes
// two paths cut at the limit as the same sampler.
BTO_SEMA_PATH_LIMIT :: 32

// Maximum number of samplers one function can use, directly and through its calls, when checking
// that each sampler samples or compares but not both. More samplers than this is an error. This
// limit is necessary to bound the work, since structs reused as fields can hold exponentially many
// samplers.
BTO_SEMA_SAMPLER_LIMIT :: 1024

// Longest identifier given in a 'did you mean' hint.
BTO_SEMA_TYPO_LIMIT :: 64

// Maximum number of character comparisons spent on 'did you mean' hints in one run of sema.
// Unknown identifiers past this get no hint. This limit is necessary to prevent quadratic behavior
// as each unknown identifier is compared against every visible identifier.
BTO_SEMA_TYPO_BUDGET :: (1<<24)

// Number of times one proof about indices, counts, and 'requires' clauses splits a form at the
// bounds of a 'const for' variable. Past this a form is bounded by the ranges of its unknowns
// alone, which can refuse an index that is always in range but never accepts one that isn't.
BTO_AFFINE_STEPS :: (1<<14)
OS_WINDOWS       :: 1
ARCH_X86_64      :: 1
COMPILER_CLANG   :: 1
ABI_MSVC         :: 1
NULLPTR          :: 0

Sint8    :: i8
Sint16   :: i16
Sint32   :: i32
Sint64   :: i64
Uint8    :: u8
Uint16   :: u16
Uint32   :: u32
Uint64   :: u64
Float32  :: f32
Float64  :: f64
Length   :: u64
Offset   :: Uint64
Address  :: u64
Bool     :: bool
Location :: Uint32
String   :: string
Bytes    :: []byte
Words    :: []u32

Elements :: struct {
	buffer: rawptr,
	length: Length,
}

LOCATION_NONE :: 0xffffffff

Status :: enum i32 {
	OK            = 0,
	OOM           = 1,
	IO            = 2,
	EOS           = 3,
	NOT_FOUND     = 4,
	INVALID       = 5,
	UNSUPPORTED   = 6,
	UNIMPLEMENTED = 7,
	LEX           = 8,
	PARSE         = 9,
	SEMA          = 10,
	LINK          = 11,
	GEN           = 12,
}

DiagnosticKind :: enum i32 {
	ERROR   = 0,
	WARNING = 1,
	REMARK  = 2,
	HELP    = 3,
	NOTE    = 4,
}

Float8 :: struct {
	bits: Uint8, // Not currently used but for future ML use.
} // Not currently used but for future ML use.

Float16 :: struct {
	bits: Uint16,
}

Word8 :: struct #raw_union {
	u: Uint8,
	i: Sint8,
	f: Float8,
}

Word16 :: struct #raw_union {
	u: Uint16,
	i: Sint16,
	f: Float16,
}

Word32 :: struct #raw_union {
	u: Uint32,
	i: Sint32,
	f: Float32,
}

Word64 :: struct #raw_union {
	u: Uint64,
	i: Sint64,
	f: Float64,
}

Uint128 :: struct {
	lo: Uint64,
	hi: Uint64,
}

Lanes :: struct {
	buffer: ^Uint64,
	length: Length,
}

Diagnostic :: struct {
	kind:    DiagnosticKind,
	status:  Status,
	file:    String, // or empty when unknown
	offset:  Offset, // in bytes into file, or SKD_OFFSET_NONE
	line:    Uint32, // from 1, or 0 when unknown
	column:  Uint32, // from 1, or 0 when unknown
	message: String,
}

// Binary searchable table of offsets to their source lines. Used to accelerate line and column
// lookups from byte offsets.
Locations :: struct {
	// Binary searchable table of offsets to their source lines. Used to accelerate line and column
	// lookups from byte offsets.
	buffer: ^Location,

	// Binary searchable table of offsets to their source lines. Used to accelerate line and column
	// lookups from byte offsets.
	length: Length,
}

Lines :: struct {
	starts: Locations, // backed by skd_lines_init's allocator
	length: Length,    // of the source
}

VecHeader :: struct {
	allocator: ^Allocator, // The backing allocator for this vec
	length:    Length,
	capacity:  Length,
}

VEC_ALIGNMENT :: 8

BitsetWord :: Uint64

BITSET_SHIFT :: 6

Bitset :: struct {
	allocator: ^Allocator,  // The backing allocator for this bitset
	words:     ^BitsetWord, // backed by SKDBitset::allocator
	size:      Length,
}

BigintWord :: Uint64

// Bits in a big integer. Any f64 fits when printed exactly.
BIGINT_BITS  :: 1536
BIGINT_LIMBS :: (BIGINT_BITS/BIGINT_WORD_SIZE)

Bigint :: struct {
	buffer: [24]BigintWord,
	length: Length,
}

FloatFormat :: struct {
	precision: Sint32,
	minimum:   Sint32,
	maximum:   Sint32,
}

Version :: struct {
	major: Uint8,
	minor: Uint8,
	patch: Uint8,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	status_string          :: proc(status: Status) -> String ---
	diagnostic_kind_name   :: proc(kind: DiagnosticKind) -> String ---
	memory_copy            :: proc(destination: rawptr, source: rawptr, length: Length) ---
	memory_fill            :: proc(destination: rawptr, value: Uint8, length: Length) ---
	memory_compare         :: proc(a: rawptr, b: rawptr, length: Length) -> Sint32 ---
	string_fold_equal      :: proc(lhs: String, rhs: String) -> Bool ---
	string_search          :: proc(strings: ^String, count: Length, stride: Length, name: String) -> Length ---
	string_qualify         :: proc(ctx: ^Context, allocator: ^Allocator, module: String, name: String, qualified: ^String) -> Bool ---
	string_find            :: proc(_string: String, needle: String, index: ^Length) -> Bool ---
	string_until           :: proc(_string: String, set: String) -> Length ---
	lines_init             :: proc(ctx: ^Context, lines: ^Lines, allocator: ^Allocator, source: String) -> Bool ---
	lines_find             :: proc(lines: ^Lines, offset: Length, line: ^Uint32, column: ^Uint32) ---
	diagnostic_make        :: proc(status: Status, file: String, lines: ^Lines, offset: Offset) -> Diagnostic ---
	diagnostic_bare        :: proc(status: Status) -> Diagnostic ---
	diagnostic_locate_none :: proc(udata: rawptr, at: Location) -> Diagnostic ---
}

Compare :: proc "c" (udata: rawptr, a: rawptr, b: rawptr) -> Sint32

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	sort               :: proc(data: rawptr, spare: rawptr, count: Length, size: Length, compare: Compare, udata: rawptr) ---
	vec_new_           :: proc(ctx: ^Context, vec: rawptr, allocator: ^Allocator, elem_size: Length, capacity: Length) -> Bool ---
	vec_reserve_       :: proc(ctx: ^Context, vec: rawptr, elem_size: Length, capacity: Length) -> Bool ---
	vec_resize_        :: proc(ctx: ^Context, vec: rawptr, elem_size: Length, length: Length) -> Bool ---
	vec_delete_        :: proc(vec: rawptr, elem_size: Length) ---
	vec_clone_         :: proc(ctx: ^Context, vec: rawptr, allocator: ^Allocator, elem_size: Length, source: rawptr, length: Length) -> Bool ---
	slice_new_         :: proc(ctx: ^Context, data: rawptr, length: ^Length, allocator: ^Allocator, source: rawptr, elem_size: Length, count: Length) -> Bool ---
	slice_append_      :: proc(ctx: ^Context, data: rawptr, length: ^Length, allocator: ^Allocator, source: rawptr, elem_size: Length, count: Length) -> Bool ---
	bitset_init        :: proc(ctx: ^Context, bitset: ^Bitset, allocator: ^Allocator, size: Length) -> Bool ---
	bitset_fini        :: proc(bitset: ^Bitset) ---
	bitset_resize      :: proc(ctx: ^Context, bitset: ^Bitset, size: Length) -> Bool ---
	bitset_mark_range  :: proc(bitset: ^Bitset, first: Length, count: Length) ---
	bitset_clear_range :: proc(bitset: ^Bitset, first: Length, count: Length) ---
	bitset_copy_range  :: proc(bitset: ^Bitset, to: Length, from: Length, count: Length) ---
	bitset_test_range  :: proc(bitset: ^Bitset, first: Length, count: Length) -> Bool ---
	bitset_join        :: proc(bitset: ^Bitset, other: ^Bitset) ---
	bigint_set         :: proc(big: ^Bigint, value: Uint64, shift: Length) ---
	bigint_mul         :: proc(big: ^Bigint, factor: Uint32, carry: Uint32) -> ^Bigint ---
	bigint_shift       :: proc(big: ^Bigint, bits: Length) ---
	bigint_add         :: proc(sum: ^Bigint, left: ^Bigint, right: ^Bigint) -> ^Bigint ---
	bigint_sub         :: proc(big: ^Bigint, right: ^Bigint) ---
	bigint_compare     :: proc(left: ^Bigint, right: ^Bigint) -> Sint32 ---
	bigint_bits        :: proc(big: ^Bigint) -> Sint32 ---
}

Except :: struct {
	words: [32]rawptr,
}

ExceptHandling :: struct {
	execute: proc "c" (env: ^Except, fn: proc "c" (udata: rawptr), udata: rawptr) -> Bool,
	raise:   proc "c" (env: ^Except),
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	except_execute :: proc(ctx: ^Context, env: ^Except, fn: proc "c" (udata: rawptr), udata: rawptr) -> Bool ---
	except_raise   :: proc(ctx: ^Context, env: ^Except) ---
	except_builtin :: proc() -> ^ExceptHandling ---
}

File :: struct {}

Allocator :: struct {
	alloc:   proc "c" (udata: rawptr, size: Length, alignment: Length) -> rawptr,
	realloc: proc "c" (udata: rawptr, data: rawptr, old_size: Length, new_size: Length, alignment: Length) -> rawptr,
	free:    proc "c" (udata: rawptr, data: rawptr, size: Length, alignment: Length),
	udata:   rawptr,
}

FileMode :: enum i32 {
	READ  = 0,
	WRITE = 1,
}

Filesystem :: struct {
	open:    proc "c" (udata: rawptr, path: String, mode: FileMode, file: ^^File) -> Status,
	close:   proc "c" (udata: rawptr, file: ^File) -> Status,
	query:   proc "c" (udata: rawptr, file: ^File, length: ^Uint64) -> Bool,
	read:    proc "c" (udata: rawptr, file: ^File, offset: Offset, data: rawptr, length: Uint64, transferred: ^Uint64) -> Status,
	write:   proc "c" (udata: rawptr, file: ^File, offset: Offset, data: rawptr, length: Uint64, transferred: ^Uint64) -> Status,
	abspath: proc "c" (udata: rawptr, path: String, allocator: ^Allocator, result: ^String) -> Status,
	udata:   rawptr,
}

Clock :: struct {
	now:   proc "c" (udata: rawptr) -> Uint64,
	udata: rawptr,
}

Random :: struct {
	fill:  proc "c" (udata: rawptr, data: rawptr, size: Length) -> Bool,
	udata: rawptr,
}

System :: struct {
	filesystem: ^Filesystem,
	allocator:  ^Allocator,      // the host allocator, beneath every other allocator
	random:     ^Random,
	clock:      ^Clock,
	except:     ^ExceptHandling, // the built-in exception handling of the target when null
}

// Called with each diagnostic as it is reported.
Reporter :: struct {
	display: proc "c" (udata: rawptr, diagnostic: ^Diagnostic),
	udata:   rawptr,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	alloc        :: proc(ctx: ^Context, allocator: ^Allocator, size: Length, alignment: Length, zero: Bool) -> rawptr ---
	alloc_array  :: proc(ctx: ^Context, allocator: ^Allocator, size: Length, count: Length, alignment: Length, zero: Bool) -> rawptr ---
	realloc      :: proc(ctx: ^Context, allocator: ^Allocator, data: rawptr, old_size: Length, new_size: Length, alignment: Length) -> rawptr ---
	alloc_fail   :: proc(ctx: ^Context) -> rawptr ---
	free         :: proc(allocator: ^Allocator, data: rawptr, size: Length, alignment: Length) ---
	file_open    :: proc(filesystem: ^Filesystem, path: String, mode: FileMode, file: ^^File) -> Status ---
	file_close   :: proc(filesystem: ^Filesystem, file: ^File) -> Status ---
	file_query   :: proc(filesystem: ^Filesystem, file: ^File, length: ^Uint64) -> Bool ---
	file_read    :: proc(filesystem: ^Filesystem, file: ^File, offset: Offset, data: rawptr, length: Uint64, transferred: ^Uint64) -> Status ---
	file_write   :: proc(filesystem: ^Filesystem, file: ^File, offset: Offset, data: rawptr, length: Uint64, transferred: ^Uint64) -> Status ---
	file_load    :: proc(ctx: ^Context, filesystem: ^Filesystem, path: String, allocator: ^Allocator, contents: ^String) -> Status ---
	file_abspath :: proc(filesystem: ^Filesystem, path: String, allocator: ^Allocator, result: ^String) -> Status ---
}

ArenaChunk :: struct {}

Arena :: struct {
	allocator:  Allocator,  // allocates from this arena
	backing:    ^Allocator, // The backing allocator for this arena
	chunk:      ^ArenaChunk,
	chunk_size: Length,
	last:       ^Uint8,
	next:       ^Arena,     // The next usable arena in the held or free scratch lists
	prev:       ^Arena,     // previous arena in the same list
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	arena_init    :: proc(arena: ^Arena, backing: ^Allocator, chunk_size: Length) ---
	arena_alloc   :: proc(arena: ^Arena, size: Length, alignment: Length) -> rawptr ---
	arena_realloc :: proc(arena: ^Arena, data: rawptr, old_size: Length, new_size: Length, alignment: Length) -> rawptr ---
	arena_free    :: proc(arena: ^Arena, data: rawptr) ---
	arena_reset   :: proc(arena: ^Arena) ---
	arena_fini    :: proc(arena: ^Arena) ---
}

HASH_SEED :: 0xcbf29ce484222325

HashSeed :: struct {
	k0: Uint64,
	k1: Uint64,
}

// Digest of any hash kind. SHA-256 fills all 32 bytes, MD5 and DXBC the first 16 with zeros after.
// Source files in the IR are identified by the SHA-256 of their text. Metal libraries contain the
// SHA-256 of every module, and DXIL containers the MD5 of their bitcode and a DXBC checksum.
Digest :: struct {
	bytes: [32]Uint8,
}

HashKind :: enum i32 {
	MD5    = 0,
	SHA256 = 1,
	DXBC   = 2, // Identical to MD5 except finalization uses a different padding scheme
}

// Incremental MD5 or SHA-256 state.
HashState :: struct {
	kind:   HashKind,
	state:  [8]Uint32,
	block:  [64]Uint8,
	length: Uint64, // bytes fed so far
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	hash_begin  :: proc(hash: ^HashState, kind: HashKind) ---
	hash_update :: proc(hash: ^HashState, data: rawptr, length: Length) ---
	hash_stream :: proc(hash: ^HashState, stream: ^Stream, from: Offset, to: Offset) ---
	hash_final  :: proc(hash: ^HashState) -> Digest ---
	hash_bytes  :: proc(hash: Uint64, data: rawptr, length: Length) -> Uint64 ---
}

TableEqual :: proc "c" (udata: rawptr, index: Uint32, key: rawptr) -> Bool

TABLE_START :: LENGTH_MAX

TableSlot :: struct {
	hash:   Uint64,
	value:  Uint32,
	spread: Uint32,
}

Table :: struct {
	allocator: ^Allocator, // The backing allocator for this table
	slots:     ^TableSlot,
	capacity:  Length,
	count:     Length,
	seed:      HashSeed,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	table_spread  :: proc(seed: HashSeed, hash: Uint64) -> Length ---
	table_init    :: proc(table: ^Table, allocator: ^Allocator, seed: HashSeed) ---
	table_insert  :: proc(ctx: ^Context, table: ^Table, hash: Uint64, index: Uint32) -> Bool ---
	table_replace :: proc(table: ^Table, cursor: Length, index: Uint32) ---
	table_clear   :: proc(table: ^Table) ---
	table_fini    :: proc(table: ^Table) ---
}

skd_pointer_table_compare :: NULLPTR
skd_u64_table_compare     :: NULLPTR

Types :: struct {
	buffer: ^^Type,
	length: Length,
}

TypeFields :: struct {
	buffer: ^TypeField,
	length: Length,
}

Enums :: struct {
	buffer: ^Enumerator,
	length: Length,
}

Ranges :: struct {
	buffer: ^Range,
	length: Length,
}

Args :: struct {
	buffer: ^Arg,
	length: Length,
}

Values :: struct {
	buffer: ^Uint64,
	length: Length,
}

TYPE_SPANS      :: 16
TYPE_SIZE_LIMIT :: (2<<30)
TYPE_ANY_COUNT  :: 0xffffffff

// Deepest nesting of types, counting every level from the type to its scalars.
TYPE_DEPTH :: (DEPTH/16)

Space :: enum i32 {
	THREAD    = 0,
	WORKGROUP = 1,
	STORAGE   = 2,
	CONSTANT  = 3,
	IMAGE     = 4,
	COUNT     = 5,
}

ScalarKind :: enum i32 {
	BOOL  = 0,
	SINT  = 1,
	UINT  = 2,
	FLOAT = 3,
}

ScalarKinds :: enum i32 {
	BOOL    = 1,
	SINT    = 2,
	UINT    = 4,
	INT     = 6,
	FLOAT   = 8,
	NUMBER  = 14,
	BITWISE = 7,
	ANY     = 15,
}

TypeKind :: enum i32 {
	SCALAR  = 0,
	VECTOR  = 1,
	MATRIX  = 2,
	ARRAY   = 3,
	TABLE   = 4,
	ENUM    = 5,
	DOMAIN  = 6,
	STRUCT  = 7,
	SIG     = 8,
	FN      = 9,
	TUPLE   = 10,
	REF     = 11,
	IMAGE   = 12,
	SAMPLER = 13,
	SPACE   = 14,
	PARAM   = 15,
	POISON  = 16,
	INFER   = 17,
	COUNT   = 18,
}

TypeKindRow :: struct {
	text:      String,
	ir:        Bool,
	least:     Uint32,
	most:      Uint32,
	args:      Uint32,
	low:       Uint64,
	high:      Uint64,
	first:     Uint32,
	lanes:     Uint32,
	nominal:   Bool,
	aggregate: Bool,
}

Bound :: enum i32 {
	ANY             = 0,
	NUMERIC         = 1,
	INTEGRAL        = 2,
	SIGNED          = 3,
	UNSIGNED        = 4,
	FLOATING        = 5,
	BOOLEAN         = 6,
	NUMERIC_VECTOR  = 7,
	INTEGRAL_VECTOR = 8,
	SIGNED_VECTOR   = 9,
	UNSIGNED_VECTOR = 10,
	FLOATING_VECTOR = 11,
	BOOLEAN_VECTOR  = 12,
	NUMERIC_LIKE    = 13,
	INTEGRAL_LIKE   = 14,
	SIGNED_LIKE     = 15,
	UNSIGNED_LIKE   = 16,
	FLOATING_LIKE   = 17,
	BOOLEAN_LIKE    = 18,
	READABLE        = 19,
	WRITABLE        = 20,
	ATOMIC          = 21,
	COUNT           = 22,
}

StructFlag :: enum i32 {
	BOUND   = 1,
	DATA    = 2,
	FEATURE = 4,
}

LayoutRule :: enum i32 {
	NONE   = 0,
	STD140 = 1,
	STD430 = 2,
	SCALAR = 3,
	COUNT  = 4,
}

ImageKind :: enum i32 {
	STORAGE    = 0,
	SAMPLED    = 1,
	TEXTURE    = 2,
	KIND_COUNT = 3,
}

ImageDimension :: enum i32 {
	NONE            = 0,
	D1              = 1,
	D2              = 2,
	D3              = 3,
	CUBE            = 4,
	DIMENSION_COUNT = 5,
}

ImageDimensionRow :: struct {
	dimensions:   Uint32,
	coordinates:  Uint32,
	sizes:        Uint32,
	layer_lane:   Bool,
	layered:      Bool,
	multisampled: Bool,
	flat:         Bool,
	sparse:       Bool,
	fetch:        Bool,
}

ScalarType :: struct {
	kind: ScalarKind,
	bits: Uint32,
}

ImageInfo :: struct {
	dimensions:   Uint32, // 1, 2, or 3, or 6 for a cube
	kind:         ImageKind,
	layered:      Bool,
	multisampled: Bool,
}

Enumerator :: struct {
	name:  String,
	value: Sint64,
}

Range :: struct {
	low:  Uint64,
	high: Uint64,
}

Arg :: struct {
	type:  ^Type,
	value: Values,
}

TypeFlag :: enum i32 {
	GENERIC            = 1,
	HANDLES            = 2,
	TEXELS             = 4,
	PADDED             = 8,     // ARRAY / MATRIX / TABLE
	SAMPLED            = 16,
	RUNTIME            = 32,

	// Kind-specific flags sharing non-overlapping base flag bits:
	IMAGE_MULTISAMPLED = 8,     // IMAGE
	IMAGE_LAYERED      = 32768, // IMAGE
	SIG_CONST          = 32768, // SIG
}

TYPE_HEAP_SHIFT      :: 6
TYPE_HEAP_MASK       :: 3
TYPE_DEPTH_SHIFT     :: 8
TYPE_DEPTH_MASK      :: 0x7f
TYPE_ALIGN_MASK      :: 0x0f
TYPE_NATURAL_SHIFT   :: 4
TYPE_CONTENT_SCALARS :: 8
TYPE_CONTENT_KINDS   :: 12

Type :: struct {
	kind:  Uint8,  // SKDTypeKind
	align: Uint8,  // low 4 bits: align_log2, high 4 bits: natural_log2
	flags: Uint16, // SKDTypeFlag (0..5), heap (6..7), depth (8..14)
	size:  Uint32, // bytes, saturated at SKD_TYPE_SIZE_LIMIT + 1
}

TypeScalar :: struct {
	base:   Type,
	scalar: ScalarType,
}

TypeSpace :: struct {
	base:  Type,
	space: Space,
}

TypeRef :: struct {
	base:  Type,
	parts: [2]^Type, // [0] target, [1] space
}

// Shared layout for VECTOR, MATRIX, and ARRAY.
TypeCounted :: struct {
	base:  Type,
	elem:  ^Type,
	param: ^Type,  // non-null for generic count parameter
	count: Uint64, // concrete count when param is null (0 = unsized array)
}

TypeKeyed :: struct {
	base:  Type,
	parts: [2]^Type, // [0] key (enum or domain), [1] elem
}

TypeImage :: struct {
	base:         Type,
	texel:        ^Type,
	count_params: [2]^Type,  // [0] layers, [1] samples
	counts:       [2]Uint64, // [0] layers, [1] samples
	dimensions:   Uint8,
	image_kind:   Uint8,
}

TypeTuple :: struct {
	base:    Type,
	n_elems: Length,
}

TypeParam :: struct {
	base:     Type,
	name:     String,
	type:     ^Type, // null for type/space parameters
	index:    Uint32,
	bound:    Uint8,
	n_values: Uint16,
}

TypeFn :: struct {
	base:      Type,
	name:      String,
	signature: ^Type,
	n_args:    Length,
}

TypeField :: struct {
	type:   ^Type,
	name:   String,
	offset: Uint32,
	input:  Uint8, // 0 = data field, 1 + SKDIRContext = stage input
}

TypeSig :: struct {
	base:       Type,
	result:     ^Type,
	params:     ^^Type, // [regular..., contexts..., implicits...]
	generics:   ^Arg,
	consts:     Uint64, // bit i set when params[i] is a const param
	n_params:   Uint16,
	n_generics: Uint16,
	implicits:  Uint8,  // count of trailing implicit params
	contexts:   Uint8,  // count of 'with' context params before implicits
}

TypeStruct :: struct {
	base:         Type,
	name:         String,
	args:         ^Arg,
	contexts:     Uint32, // bitmask of SKDIRContext inputs in this struct tree
	n_args:       Uint32,
	operand:      Uint16, // [[operand(N)]] mask for image-sampling option structs
	struct_flags: Uint8,  // SKDStructFlag
	layout:       Uint8,  // SKDLayoutRule
	n_fields:     Uint32,
}

TypeEnum :: struct {
	base:       Type,
	name:       String,
	underlying: ^Type,
	n_enums:    Length,
}

TypeRange :: struct {
	low:      Uint64,
	high:     Uint64,
	position: Uint64,
}

TypeDomain :: struct {
	base:       Type,
	name:       String,
	underlying: ^Type,
	count:      Uint64, // total distinct values across all ranges, capped at 2^32
	n_ranges:   Length,
}

StructSpec :: struct {
	name:    String,
	fields:  Types,
	names:   ^String, // fields.length entries
	inputs:  ^Uint8,  // optional; fields.length entries (0 or 1 + SKDIRContext)
	args:    Args,
	operand: Uint16,  // [[operand(N)]] mask for image-sampling option structs
	flags:   Uint8,   // SKDStructFlag (BOUND, FEATURE; DATA is derived)
	layout:  LayoutRule,
}

SigSpec :: struct {
	result:    ^Type,
	params:    Types,
	generics:  Args,
	consts:    Uint64,
	implicits: Uint8,
	contexts:  Uint8,
	constant:  Bool,
}

TypeTable :: struct {
	allocator: ^Allocator,

	types: struct {
		table: Table,
		keys:  ^^Type,
	},
}

TypeCloner :: struct {
	ctx:       ^Context,
	table:     ^TypeTable,
	different: ^Type,

	clones: struct {
		table:        Table,
		keys, values: ^^Type,
	},

	nominals: struct {
		table:  Table,
		keys:   ^String,
		values: ^^Type,
	},
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	// Generic child/content/count queries (out-of-line in skd_type.c).
	type_part_count_       :: proc(type: ^Type) -> Length ---
	type_part_             :: proc(type: ^Type, index: Length) -> ^Type ---
	type_arg_count_        :: proc(type: ^Type) -> Length ---
	type_arg_              :: proc(type: ^Type, index: Length) -> Arg ---
	type_generics_         :: proc(type: ^Type) -> Args ---
	type_contents_         :: proc(type: ^Type) -> Uint32 ---
	type_leaves_           :: proc(type: ^Type) -> Uint32 ---
	type_nodes_            :: proc(type: ^Type) -> Uint32 ---
	type_component         :: proc(type: ^Type, scalar: ^ScalarType) -> Bool ---
	type_scalar_of         :: proc(type: ^Type) -> ScalarType ---
	type_length            :: proc(type: ^Type) -> Length ---
	type_fits_kind         :: proc(type: ^Type) -> Bool ---
	type_elem              :: proc(type: ^Type) -> ^Type ---
	type_member            :: proc(type: ^Type, index: Length) -> ^Type ---
	type_name_count        :: proc(nominal: ^Type) -> Length ---
	type_name              :: proc(nominal: ^Type, index: Length) -> String ---
	type_dimension_row     :: proc(dimensions: Uint32) -> ImageDimension ---
	type_fits_handle       :: proc(handle: ^Type, bits: ^Type) -> Bool ---
	type_scalar            :: proc(kind: ScalarKind, bits: Uint32) -> ^Type ---
	type_scalar_builtin    :: proc(scalar: ScalarType) -> ^Type ---
	type_scalar_row        :: proc(scalar: ScalarType) -> Length ---
	type_scalar_name       :: proc(scalar: ScalarType) -> String ---
	type_space             :: proc(space: Space) -> ^Type ---
	type_space_name        :: proc(space: Space) -> String ---
	type_space_find        :: proc(name: String, space: ^Space) -> Bool ---
	type_bound_name        :: proc(bound: Bound) -> String ---
	type_bound_kinds       :: proc(bound: Bound) -> Uint32 ---
	type_bound_restrict    :: proc(bound: Bound, kinds: Uint32, found: ^Bound) -> Bool ---
	type_bound_find        :: proc(name: String, bound: ^Bound) -> Bool ---
	type_bound_allows      :: proc(bound: Bound, type: ^Type) -> Bool ---
	type_is_space          :: proc(type: ^Type) -> Bool ---
	type_readable          :: proc(space: ^Type) -> Bool ---
	type_writable          :: proc(space: ^Type) -> Bool ---
	type_builtin_at        :: proc(index: Length, scalar: ^ScalarType, cols: ^Uint32, rows: ^Uint32) -> Bool ---
	type_product           :: proc(lhs: ^Type, rhs: ^Type, cols: ^Arg, rows: ^Arg) -> Bool ---
	type_scalar_part       :: proc(type: ^Type) -> ^Type ---
	type_kinds             :: proc(type: ^Type) -> Uint32 ---
	type_domain_compare    :: proc(scalar: ScalarType, a: Uint64, b: Uint64) -> Sint32 ---
	type_domain_count      :: proc(domain: ^Type) -> Uint64 ---
	type_domain_at         :: proc(domain: ^Type, position: Uint64) -> Uint64 ---
	type_domain_find       :: proc(domain: ^Type, value: Uint64, position: ^Uint64) -> Bool ---
	type_domain_find_range :: proc(domain: ^Type, low: Uint64, high: Uint64, first: ^Uint64, last: ^Uint64) -> Bool ---
	type_key_find          :: proc(keys: ^Type, value: Uint64, position: ^Uint64) -> Bool ---
	type_key_count         :: proc(keys: ^Type) -> Uint64 ---
	type_enum_find         :: proc(enumeration: ^Type, value: Sint64, position: ^Uint64) -> Bool ---
	type_next_run          :: proc(keys: ^Type, cursor: ^Length, position: ^Uint64, run: ^Range) -> Bool ---

	// Interning, construction, cloning, substitution, and image helpers.
	type_table_init     :: proc(table: ^TypeTable, allocator: ^Allocator, seed: HashSeed) ---
	type_adopt          :: proc(table: ^TypeTable, ctx: ^Context, type: ^^Type) -> Bool ---
	type_intern_counted :: proc(table: ^TypeTable, ctx: ^Context, kind: TypeKind, elem: ^Type, count: Arg, type: ^^Type) -> Bool ---
	type_intern_vector  :: proc(table: ^TypeTable, ctx: ^Context, scalar: ScalarType, lanes: Uint32, type: ^^Type) -> Bool ---
	type_intern_matrix  :: proc(table: ^TypeTable, ctx: ^Context, scalar: ScalarType, cols: Uint32, rows: Uint32, type: ^^Type) -> Bool ---
	type_intern_array   :: proc(table: ^TypeTable, ctx: ^Context, elem: ^Type, count: Uint64, type: ^^Type) -> Bool ---
	type_intern_table   :: proc(table: ^TypeTable, ctx: ^Context, key: ^Type, elem: ^Type, type: ^^Type) -> Bool ---
	type_intern_ref     :: proc(table: ^TypeTable, ctx: ^Context, target: ^Type, space: Space, type: ^^Type) -> Bool ---
	type_intern_ref_in  :: proc(table: ^TypeTable, ctx: ^Context, target: ^Type, space: ^Type, type: ^^Type) -> Bool ---
	type_intern_image   :: proc(table: ^TypeTable, ctx: ^Context, texel: ^Type, info: ImageInfo, layers: Arg, samples: Arg, type: ^^Type) -> Bool ---
	type_intern_tuple   :: proc(table: ^TypeTable, ctx: ^Context, elems: ^^Type, count: Length, type: ^^Type) -> Bool ---
	type_intern_param   :: proc(table: ^TypeTable, ctx: ^Context, name: String, index: Uint32, bound: Bound, held: ^Type, values: Ranges, type: ^^Type) -> Bool ---
	type_intern_fn      :: proc(table: ^TypeTable, ctx: ^Context, signature: ^Type, name: String, args: Args, type: ^^Type) -> Bool ---
	type_intern_sig     :: proc(table: ^TypeTable, ctx: ^Context, signature: ^Type, type: ^^Type) -> Bool ---
	type_make_sig       :: proc(table: ^TypeTable, ctx: ^Context, spec: ^SigSpec, type: ^^Type) -> Bool ---
	type_make_struct    :: proc(table: ^TypeTable, ctx: ^Context, allocator: ^Allocator, spec: ^StructSpec, type: ^^Type) -> Bool ---
	type_make_enum      :: proc(table: ^TypeTable, ctx: ^Context, allocator: ^Allocator, name: String, underlying: ^Type, enums: Enums, type: ^^Type) -> Bool ---
	type_make_domain    :: proc(table: ^TypeTable, ctx: ^Context, allocator: ^Allocator, name: String, underlying: ^Type, ranges: Ranges, type: ^^Type) -> Bool ---
	type_header_size    :: proc(kind: TypeKind) -> Length ---
	type_byte_size      :: proc(type: ^Type) -> Length ---
	type_checked_size   :: proc(type: ^Type, limit: Length, size: ^Length) -> Bool ---
	type_finish         :: proc(type: ^Type) ---
	type_cloner_init    :: proc(cloner: ^TypeCloner, ctx: ^Context, table: ^TypeTable) ---
	type_cloner_fini    :: proc(cloner: ^TypeCloner) ---
	type_clone          :: proc(cloner: ^TypeCloner, prefix: String, source: ^Type, type: ^^Type) ---
	type_deduce         :: proc(ctx: ^Context, pattern: ^Type, type: ^Type, bindings: ^Arg) -> Bool ---
	arg_equal           :: proc(a: Arg, b: Arg) -> Bool ---
	arg_allows          :: proc(param: ^Type, arg: Arg) -> Bool ---
	type_substitute     :: proc(table: ^TypeTable, ctx: ^Context, type: ^Type, bindings: ^Arg, result: ^^Type) ---
	type_hash           :: proc(hash: Uint64, type: ^Type) -> Uint64 ---
	type_print          :: proc(stream: ^Stream, type: ^Type) ---
	type_print_open     :: proc(stream: ^Stream, type: ^Type, open: ^Types) ---
	type_print_generics :: proc(stream: ^Stream, generics: Args) ---
	type_print_arg      :: proc(stream: ^Stream, arg: Arg) ---
}

Operator :: enum i32 {
	NONE   = 0,
	ADD    = 1,
	SUB    = 2,
	MUL    = 3,
	DIV    = 4,
	MOD    = 5,
	POW    = 6,
	BAND   = 7,
	BOR    = 8,
	BXOR   = 9,
	BNOT   = 10,
	LSHIFT = 11,
	RSHIFT = 12,
	LAND   = 13,
	LOR    = 14,
	LNOT   = 15,
	EQ     = 16,
	NE     = 17,
	LT     = 18,
	LEQ    = 19,
	GT     = 20,
	GEQ    = 21,
	ANY    = 22,
	ALL    = 23,
	AT     = 24,
}

OperatorRow :: struct {
	name:     String,
	kinds:    Uint8,
	enums:    Bool,
	matrices: Bool,
}

Const :: struct {
	type:   ^Type,
	values: Lanes,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	operator_row :: proc(op: Operator) -> ^OperatorRow ---
}

// Radix accepting any literal prefix: 0b, 0o, 0x, or none.
CONST_RADIX_ANY :: 0

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	// Integer literal parser. False on mismatched radix, invalid digit, no digits, or overflow.
	const_parse_integer :: proc(text: String, radix: Uint32, value: ^Uint64) -> Bool ---

	// Real literal parser, rounding to nearest into bits of type. Prefixed literals parse as integers.
	// False on malformed text.
	const_parse :: proc(text: String, radix: Uint32, type: ^Type, bits: ^Uint64) -> Bool ---

	// Real literal truncated toward zero to integer magnitude. False when out of range.
	const_truncate    :: proc(text: String, negate: Bool, magnitude: ^Uint64) -> Bool ---
	const_offset      :: proc(type: ^Type, index: Length) -> Length ---
	const_init        :: proc(ctx: ^Context, constant: ^Const, allocator: ^Allocator, type: ^Type) -> Bool ---
	const_copy        :: proc(out: ^Const, offset: Length, _in: ^Const) -> Length ---
	const_normalize   :: proc(type: ^Type, value: Uint64) -> Uint64 ---
	const_round       :: proc(type: ^Type, lane: Uint64) -> Uint64 ---
	const_real        :: proc(type: ^Type, value: Float64) -> Uint64 ---
	const_number      :: proc(type: ^Type, number: Sint64) -> Uint64 ---
	const_instantiate :: proc(generic: Uint64, param: ^Type, type: ^Type) -> Uint64 ---
	const_lookup      :: proc(ctx: ^Context, allocator: ^Allocator, table: ^Const, key: ^Const, result: ^Const, error: ^String) -> Status ---
	const_swizzle     :: proc(ctx: ^Context, allocator: ^Allocator, base: ^Const, components: String, type: ^Type, result: ^Const) -> Bool ---
	const_pack        :: proc(single: Uint64, half: Uint64) -> Uint64 ---
	const_encode      :: proc(scalar: ScalarType, value: Uint64) -> Uint64 ---
	const_decode      :: proc(scalar: ScalarType, bits: Uint64) -> Uint64 ---
	const_store       :: proc(type: ^Type, at: ^Uint8, lanes: ^Uint64, i: ^Length) ---
	const_load        :: proc(type: ^Type, at: ^Uint8, lanes: ^Uint64, i: ^Length) ---
}

StreamRead  :: proc "c" (stream: ^Stream, offset: Offset, data: rawptr, length: Uint64, transferred: ^Uint64) -> Status
StreamWrite :: proc "c" (stream: ^Stream, offset: Offset, data: rawptr, length: Uint64) -> Status

// Display callback for pointers. skd_fmt has no format for them. The address of the value is passed
// along with the SKDTag.
StreamDisplay :: proc "c" (stream: ^Stream, data: rawptr, tag: Uint32)

Stream :: struct {
	read:    StreamRead,
	write:   StreamWrite,
	display: StreamDisplay, // skd_stream_display unless set
	status:  Status,
	offset:  Offset,
}

MemoryStream :: struct {
	stream: Stream,
	memory: String,
}

FileStream :: struct {
	stream:     Stream,
	filesystem: ^Filesystem,
	file:       ^File,
}

// Growable stream over memory. The first SKD_BUFFER_CAPACITY bytes are stored inline. Streams with
// an allocator move to the heap past that.
BufferStream :: struct {
	stream:    Stream,
	ctx:       ^Context,
	allocator: ^Allocator, // The backing allocator for this stream
	heap:      ^Uint8,
	length:    Length,
	capacity:  Length,
	storage:   [4096]Uint8,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	stream_init          :: proc(stream: ^Stream, read: StreamRead, write: StreamWrite) ---
	stream_display       :: proc(stream: ^Stream, data: rawptr, tag: Uint32) ---
	stream_seek          :: proc(stream: ^Stream, offset: Offset) ---
	stream_read_at       :: proc(stream: ^Stream, offset: Offset, data: rawptr, length: Uint64) -> Uint64 ---
	stream_write_at      :: proc(stream: ^Stream, offset: Offset, data: rawptr, length: Uint64) ---
	stream_read          :: proc(stream: ^Stream, data: rawptr, length: Uint64) -> Uint64 ---
	stream_read_exact_at :: proc(stream: ^Stream, offset: Offset, data: rawptr, length: Uint64) ---
	stream_read_exact    :: proc(stream: ^Stream, data: rawptr, length: Uint64) ---
	stream_read_u32      :: proc(stream: ^Stream) -> Uint32 ---
	stream_read_u64      :: proc(stream: ^Stream) -> Uint64 ---
	stream_write         :: proc(stream: ^Stream, data: rawptr, length: Uint64) ---
	stream_write_u8      :: proc(stream: ^Stream, value: Uint8) ---
	stream_write_u16     :: proc(stream: ^Stream, value: Uint16) ---
	stream_write_u32     :: proc(stream: ^Stream, value: Uint32) ---
	stream_write_u64     :: proc(stream: ^Stream, value: Uint64) ---
	stream_align         :: proc(stream: ^Stream, start: Offset, alignment: Uint64) ---
	stream_print         :: proc(stream: ^Stream, _string: String) ---
	stream_print_char    :: proc(stream: ^Stream, value: Uint8) ---
	stream_print_u64     :: proc(stream: ^Stream, value: Uint64) ---
	stream_print_s64     :: proc(stream: ^Stream, value: Sint64) ---
	stream_print_base    :: proc(stream: ^Stream, value: Uint64, base: Uint32, digits: Uint32) ---
	stream_print_repeat  :: proc(stream: ^Stream, _c: Uint8, count: Length) ---
	stream_print_quoted  :: proc(stream: ^Stream, text: String) -> ^Stream ---
	memory_stream_init   :: proc(memory_stream: ^MemoryStream, memory: String) -> ^Stream ---
	file_stream_init     :: proc(file_stream: ^FileStream, filesystem: ^Filesystem, file: ^File) -> ^Stream ---
	buffer_stream_init   :: proc(buffer_stream: ^BufferStream, ctx: ^Context, allocator: ^Allocator) -> ^Stream ---
	buffer_stream_result :: proc(buffer_stream: ^BufferStream, result: ^String) -> Status ---
	buffer_stream_reset  :: proc(buffer_stream: ^BufferStream) ---
	buffer_stream_fini   :: proc(buffer_stream: ^BufferStream) ---
}

Tag :: enum i32 {
	S8      = 0,
	S16     = 1,
	S32     = 2,
	S64     = 3,
	U8      = 4,
	U16     = 5,
	U32     = 6,
	U64     = 7,
	F32     = 8,
	F64     = 9,
	BOOL    = 10,
	STRING  = 11,

	// Pointer tags, left to SKDStream::display.
	POINTER = 12,

	// Pointer tags, left to SKDStream::display.
	TYPE    = 13,

	// Pointer tags, left to SKDStream::display.
	ARG     = 14,
}

Any :: struct {
	data: rawptr,
	tag:  Tag,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	fmt_ :: proc(stream: ^Stream, format: String, args: ^Any, count: Length) -> Bool ---
}

// Scratch memory of one execute, released together when the execute returns or raises.
Stack :: struct {
	ctx:   ^Context,
	arena: ^Arena,
}

Execute :: proc "c" (stack: ^Stack, udata: rawptr)

Span :: struct {
	name:  String,
	begin: Uint64,
	end:   Uint64,
}

Context :: struct {
	version:  Version,
	system:   ^System,
	reporter: ^Reporter,
	except:   ^ExceptHandling,
	env:      ^Except,
	spans:    ^Span,        // backed by the system's allocator
	open:     ^Uint32,      // spans not ended yet, innermost last, backed by the system's allocator
	acquired: ^Arena,       // acquired scratch arenas, backed by the system's allocator
	free:     ^Arena,       // released scratch arenas with the first chunk still allocated, backed by the system's allocator
	message:  BufferStream, // backed by the system's allocator
	raised:   Status,       // by the running execute
	oom:      Bool,         // set by skd_raise, never cleared
	seed:     HashSeed,
	seeds:    Uint64,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	context_init    :: proc(ctx: ^Context, system: ^System, reporter: ^Reporter) -> Bool ---
	report_         :: proc(ctx: ^Context, diag: Diagnostic, format: String, args: ^Any, count: Length) ---
	context_execute :: proc(ctx: ^Context, fn: Execute, udata: rawptr) -> Status ---
	raise           :: proc(ctx: ^Context, status: Status) -> Bool ---
	profile_begin   :: proc(ctx: ^Context, name: String) ---
	profile_end     :: proc(ctx: ^Context, status: Status) -> Status ---
	profile_write   :: proc(ctx: ^Context, stream: ^Stream) ---

	// False when a scratch arena was never released.
	context_fini           :: proc(ctx: ^Context) -> Bool ---
	acquire_scratch        :: proc(ctx: ^Context) -> ^Arena ---
	acquire_seed           :: proc(ctx: ^Context) -> HashSeed ---
	release_scratch        :: proc(ctx: ^Context, scratch: ^Arena) ---
	acquire_scratch_vec_   :: proc(ctx: ^Context, elem_size: Length, capacity: Length) -> rawptr ---
	release_scratch_vec_   :: proc(ctx: ^Context, vec: rawptr) ---
	acquire_scratch_table  :: proc(ctx: ^Context) -> Table ---
	release_scratch_table  :: proc(ctx: ^Context, table: ^Table) ---
	acquire_scratch_map_   :: proc(ctx: ^Context, table: ^Table, keys: rawptr, key_size: Length, values: rawptr, value_size: Length, capacity: Length) ---
	acquire_scratch_bitset :: proc(ctx: ^Context, size: Length) -> Bitset ---
	release_scratch_bitset :: proc(ctx: ^Context, bitset: ^Bitset) ---
	acquire_scratch_stream :: proc(ctx: ^Context, stream: ^BufferStream) -> ^Stream ---
	release_scratch_stream :: proc(ctx: ^Context, stream: ^BufferStream) ---
}

IREdit  :: struct {}
IRFrame :: struct {}
IRImms  :: Lanes

IRInsts :: struct {
	buffer: ^IRSlot,
	length: Length,
}

IRBlocks :: struct {
	buffer: ^^IRBlock,
	length: Length,
}

IRValueInfos :: struct {
	buffer: ^IRValueInfo,
	length: Length,
}

IRBindings :: struct {
	buffer: ^IRBinding,
	length: Length,
}

IRFunctions :: struct {
	buffer: ^^IRFunction,
	length: Length,
}

IRNames :: struct {
	buffer: ^String,
	length: Length,
}

IRFiles :: struct {
	buffer: ^IRFile,
	length: Length,
}

IRAliases :: struct {
	buffer: ^IRAlias,
	length: Length,
}

IRCallees :: struct {
	buffer: ^IRCallee,
	length: Length,
}

IRGlobals :: struct {
	buffer: ^^IRGlobal,
	length: Length,
}

IRModules :: struct {
	buffer: ^^IRModule,
	length: Length,
}

IRVisit    :: proc "c" (udata: rawptr, inst: ^IRInst) -> Bool
IRLocateFn :: proc "c" (udata: rawptr, at: Location) -> Diagnostic

IRLocate :: struct {
	fn:    IRLocateFn,
	udata: rawptr,
}

IROpcode :: enum i32 {
	NOP                = 0,
	UNDEF              = 1,
	IADD               = 2,
	FADD               = 3,
	ISUB               = 4,
	FSUB               = 5,
	IMUL               = 6,
	FMUL               = 7,
	IDIV               = 8,
	UDIV               = 9,
	FDIV               = 10,
	IREM               = 11,
	UREM               = 12,
	FREM               = 13,
	IADDC              = 14,
	ISUBB              = 15,
	IMULE              = 16,
	UMULE              = 17,
	IADDSAT            = 18,
	UADDSAT            = 19,
	ISUBSAT            = 20,
	USUBSAT            = 21,
	IMADSAT            = 22,
	UMADSAT            = 23,
	IABSDIFF           = 24,
	UABSDIFF           = 25,
	IHADD              = 26,
	UHADD              = 27,
	IRHADD             = 28,
	URHADD             = 29,
	IMULHI             = 30,
	UMULHI             = 31,
	IMADHI             = 32,
	UMADHI             = 33,
	IMUL24             = 34,
	UMUL24             = 35,
	IMAD24             = 36,
	UMAD24             = 37,
	IMAD               = 38,
	INEG               = 39,
	FNEG               = 40,
	IMIN               = 41,
	UMIN               = 42,
	FMIN               = 43,
	IMAX               = 44,
	UMAX               = 45,
	FMAX               = 46,
	IMIN3              = 47,
	UMIN3              = 48,
	FMIN3              = 49,
	IMAX3              = 50,
	UMAX3              = 51,
	FMAX3              = 52,
	IMED3              = 53,
	UMED3              = 54,
	FMED3              = 55,
	FABS               = 56,
	FSIGN              = 57,
	FFLOOR             = 58,
	FTRUNC             = 59,
	IABS               = 60,
	FCANONICALIZE      = 61,
	FMA                = 62,
	FROUND             = 63,
	FCEIL              = 64,
	FFRACT             = 65,
	ISIGN              = 66,
	FRADIANS           = 67,
	FDEGREES           = 68,
	FSIN               = 69,
	FCOS               = 70,
	FTAN               = 71,
	FASIN              = 72,
	FACOS              = 73,
	FATAN              = 74,
	FSINH              = 75,
	FCOSH              = 76,
	FTANH              = 77,
	FASINH             = 78,
	FACOSH             = 79,
	FATANH             = 80,
	FATAN2             = 81,
	FSINPI             = 82,
	FCOSPI             = 83,
	FTANPI             = 84,
	FSINCOS            = 85,
	FPOW               = 86,
	FEXP               = 87,
	FLOG               = 88,
	FEXP2              = 89,
	FLOG2              = 90,
	FEXP10             = 91,
	FLOG10             = 92,
	FSQRT              = 93,
	FRSQRT             = 94,
	FCLAMP             = 95,
	UCLAMP             = 96,
	ICLAMP             = 97,
	FSATURATE          = 98,
	FMIX               = 99,
	FSTEP              = 100,
	FSMOOTHSTEP        = 101,
	FMODF              = 102,
	FFREXP             = 103,
	FLDEXP             = 104,
	FNEXTAFTER         = 105,
	FLENGTH            = 106,
	FDIST              = 107,
	FNORMALIZE         = 108,
	FFACEFORWARD       = 109,
	FREFLECT           = 110,
	FREFRACT           = 111,
	MFDET              = 112,
	MFINV              = 113,
	ILSB               = 114,
	IMSB               = 115,
	UMSB               = 116,
	BCOUNT             = 117,
	BREV               = 118,
	ICLZ               = 119,
	ICTZ               = 120,
	PACKSNORM4X8       = 121,
	PACKUNORM4X8       = 122,
	PACKSNORM2X16      = 123,
	PACKUNORM2X16      = 124,
	PACKHALF2X16       = 125,
	UNPACKSNORM4X8     = 126,
	UNPACKUNORM4X8     = 127,
	UNPACKSNORM2X16    = 128,
	UNPACKUNORM2X16    = 129,
	UNPACKHALF2X16     = 130,
	PACKUNORM10A2      = 131,
	PACKSNORM10A2      = 132,
	PACKUNORM565       = 133,
	PACKSRGB4X8        = 134,
	UNPACKUNORM10A2    = 135,
	UNPACKSNORM10A2    = 136,
	UNPACKUNORM565     = 137,
	UNPACKSRGB4X8      = 138,
	PACK8              = 139,
	PACKCLAMPU8        = 140,
	PACKCLAMPS8        = 141,
	UNPACKU8           = 142,
	UNPACKS8           = 143,
	PACKHALF           = 144,
	UNPACKHALF         = 145,
	IPOWI_VIRT         = 146,
	FPOWI_VIRT         = 147,
	IDOT               = 148,
	FDOT               = 149,
	DOT4ADDI8          = 150,
	DOT4ADDU8          = 151,
	FDOT2ADD           = 152,
	MSAD               = 153,
	FCROSS             = 154,
	MFMUL              = 155,
	MTRANSPOSE         = 156,
	DPDX               = 157,
	DPDY               = 158,
	DPDXFINE           = 159,
	DPDYFINE           = 160,
	DPDXCOARSE         = 161,
	DPDYCOARSE         = 162,
	FWIDTHFINE         = 163,
	FWIDTHCOARSE       = 164,
	FWIDTH             = 165,
	ISNAN              = 166,
	ISINF              = 167,
	ISFINITE           = 168,
	ISNORMAL           = 169,
	BAND               = 170,
	BOR                = 171,
	BXOR               = 172,
	BNOT               = 173,
	ISHL               = 174,
	ISHR               = 175,
	USHR               = 176,
	IROTATE            = 177,
	BFI                = 178,
	IBFE               = 179,
	UBFE               = 180,
	IEQ                = 181,
	FEQ                = 182,
	BEQ                = 183,
	INE                = 184,
	FNE                = 185,
	BNE                = 186,
	ILT                = 187,
	ULT                = 188,
	FLT                = 189,
	ILEQ               = 190,
	ULEQ               = 191,
	FLEQ               = 192,
	IGT                = 193,
	UGT                = 194,
	FGT                = 195,
	IGEQ               = 196,
	UGEQ               = 197,
	FGEQ               = 198,
	LAND               = 199,
	LOR                = 200,
	LNOT               = 201,
	ANY                = 202,
	ALL                = 203,
	SELECT             = 204,
	CONVERT            = 205,
	BITCAST            = 206,
	CONSTRUCT          = 207,
	EXTRACT            = 208,
	INSERT             = 209,
	SHUFFLE            = 210,
	ALLOCA             = 211,
	GLOBAL             = 212,
	INPUT              = 213,
	ACCESS             = 214,
	LOAD               = 215,
	STORE              = 216,
	IMGLOAD            = 217,
	IMGSTORE           = 218,
	LAYER              = 219,
	SAMPLED            = 220,
	MEMBER_VIRT        = 221,
	RANK_VIRT          = 222,
	SAMPLE             = 223,
	SAMPLELOD          = 224,
	GATHER             = 225,
	QUERYLOD           = 226,
	FILOGB             = 227,
	SPARSESAMPLE       = 228,
	SPARSESAMPLELOD    = 229,
	SPARSEGATHER       = 230,
	SAMPLECMP          = 231,
	SAMPLECMPLOD       = 232,
	GATHERCMP          = 233,
	SPARSESAMPLECMP    = 234,
	SPARSESAMPLECMPLOD = 235,
	SPARSEGATHERCMP    = 236,
	QUERYSIZE          = 237,
	QUERYLEVELS        = 238,
	QUERYSAMPLES       = 239,
	DEMOTE             = 240,
	BARRIER            = 241,
	FENCE              = 242,
	TEXEL              = 243,
	ATOMICLOAD         = 244,
	ATOMICSTORE        = 245,
	ATOMICXCHG         = 246,
	ATOMICCMPXCHG      = 247,
	ATOMICIADD         = 248,
	ATOMICISUB         = 249,
	ATOMICIMIN         = 250,
	ATOMICUMIN         = 251,
	ATOMICIMAX         = 252,
	ATOMICUMAX         = 253,
	ATOMICBAND         = 254,
	ATOMICBOR          = 255,
	ATOMICBXOR         = 256,
	ATOMICFADD         = 257,
	ATOMICFMIN         = 258,
	ATOMICFMAX         = 259,
	SIMDELECT          = 260,
	SIMDALL            = 261,
	SIMDANY            = 262,
	SIMDIALLEQUAL      = 263,
	SIMDFALLEQUAL      = 264,
	SIMDBALLEQUAL      = 265,
	SIMDBALLOT         = 266,
	SIMDINVERSEBALLOT  = 267,
	SIMDBALLOTBIT      = 268,
	SIMDBALLOTCOUNT    = 269,
	SIMDBALLOTLSB      = 270,
	SIMDBALLOTMSB      = 271,
	SIMDBROADCAST      = 272,
	SIMDBROADCASTFIRST = 273,
	SIMDSHUFFLE        = 274,
	SIMDSHUFFLEXOR     = 275,
	SIMDSHUFFLEUP      = 276,
	SIMDSHUFFLEDOWN    = 277,
	SIMDROTATE         = 278,
	SIMDIADD           = 279,
	SIMDFADD           = 280,
	SIMDIMUL           = 281,
	SIMDFMUL           = 282,
	SIMDIMIN           = 283,
	SIMDUMIN           = 284,
	SIMDFMIN           = 285,
	SIMDIMAX           = 286,
	SIMDUMAX           = 287,
	SIMDFMAX           = 288,
	SIMDBAND           = 289,
	SIMDBOR            = 290,
	SIMDBXOR           = 291,
	SIMDLAND           = 292,
	SIMDLOR            = 293,
	SIMDBNE            = 294,
	QUADBROADCAST      = 295,
	QUADSWAP           = 296,
	NURI               = 297,
	ISHELPERLANE       = 298,
	SLOT               = 299,
	CALL               = 300,
	PHI                = 301,
	CALL_CONST         = 302,
	PICK_CONST         = 303,
	IF                 = 304,
	IF_CONST           = 305,
	LOOP_CONST         = 306,
	IV_CONST           = 307,
	LATCH_CONST        = 308,
	LOOP               = 309,
	YIELD              = 310,
	BR                 = 311,
	BREAK              = 312,
	CONTINUE           = 313,
	RETURN             = 314,
	KILL               = 315,
	OPCODE_COUNT       = 316,
}

IRIntrinsic :: enum i32 {
	NONE     = 0,
	SIZE_OF  = 1,
	ALIGN_OF = 2,
	COUNT_OF = 3,
	COUNT    = 4,
}

IREffect :: enum i32 {
	PURE       = 0,
	CONVERGENT = 1,
	IMPURE     = 2,
	DERIVATIVE = 4,
}

IRPhase :: enum i32 {
	REAL  = 0,
	CONST = 1,
	VIRT  = 2,
}

IRDemand :: enum i32 {
	ALL     = 0,  // every bit of every operand
	PASS    = 1,  // the bits read from the result
	SELECT  = 2,  // the condition whole, the bits read from the result of either arm
	INDEX   = 3,  // the index whole, the bits read from the result of the rest
	BAND    = 4,
	BOR     = 5,
	BXOR    = 6,
	LOW     = 7,  // every bit up to the highest read from the result
	IMUL    = 8,
	ISHL    = 9,
	USHR    = 10,
	ISHR    = 11,
	IROTATE = 12,
	BREV    = 13,
	BFI     = 14,
	IBFE    = 15,
	UBFE    = 16,
	ILT     = 17, // ilt and igeq against a literal bound
	ILEQ    = 18, // ileq and igt against a literal bound less 1
	ULT     = 19, // ult and ugeq against a literal bound
	ULEQ    = 20, // uleq and ugt against a literal bound less 1
	BITCAST = 21,
	CONVERT = 22,
	CANON   = 23, // the bits read from the result when all are exponent bits, or every bit
}

IRTyping :: enum i32 {
	ANY            = 0,
	CONTROL        = 1,
	SAME           = 2,
	SAME_W32       = 3,
	SAME_MATRIX    = 4,
	SAME_SPLAT     = 5,
	BFE            = 6,
	BFI            = 7,
	COMPARE        = 8,
	CLASSIFY       = 9,
	NURI           = 10,
	INDUCTION      = 11,
	LATCH          = 12,
	POWER          = 13,
	DOT            = 14,
	CROSS          = 15,
	PRODUCT        = 16,
	TRANSPOSE      = 17,
	MEMBER         = 18,
	RANK           = 19,
	REDUCE         = 20,
	SELECT         = 21,
	CONVERT        = 22,
	BITCAST        = 23,
	CONSTRUCT      = 24,
	EXTRACT        = 25,
	INSERT         = 26,
	SHUFFLE        = 27,
	ALLOCA         = 28,
	GLOBAL         = 29,
	ACCESS         = 30,
	LOAD           = 31,
	STORE          = 32,
	TEXEL          = 33,
	IMGLOAD        = 34,
	IMGSTORE       = 35,
	INPUT          = 36,
	LAYER          = 37,
	SAMPLED        = 38,
	SLOT           = 39,
	SAMPLE         = 40,
	QUERYLOD       = 41,
	QUERY          = 42,
	CALL           = 43,
	CALL_CONST     = 44,
	PICK           = 45,
	ABSDIFF        = 46,
	DETERMINANT    = 47,
	INVERSE        = 48,
	ILOGB          = 49,
	LDEXP          = 50,
	LENGTH         = 51,
	DISTANCE       = 52,
	REFRACT        = 53,
	PACK2          = 54,
	PACK3          = 55,
	PACK4          = 56,
	UNPACK2        = 57,
	UNPACK3        = 58,
	UNPACK4        = 59,
	PACKHALF       = 60,
	UNPACKHALF     = 61,
	DOT4ADD        = 62,
	DOT2ADD        = 63,
	FREXP          = 64,
	ELECT          = 65,
	ALLEQUAL       = 66,
	BALLOT         = 67,
	BALLOTBIT      = 68,
	BALLOTCOUNT    = 69,
	BROADCASTFIRST = 70,
	BROADCAST      = 71,
	RETURN         = 72,
	PHI            = 73,
	BRANCH         = 74,
	ATOMIC         = 75,
	COUNT          = 76,
}

IROperandType :: struct {
	type:    ^Type,
	value:   Uint64,
	literal: Bool,
}

IRInstTypes :: struct {
	operands:  ^IROperandType,
	results:   ^^Type,
	named:     ^Type,
	opcode:    Uint32,
	count:     Length,
	n_results: Length,
}

IRArgKind :: enum i32 {
	VALUE = 0,
	FIELD = 1,
	MASK  = 2,
	TYPE  = 3,
}

IRArgOperand :: struct {
	kind:  IRArgKind,
	param: Uint32,
	field: Uint32,
	mask:  Uint32,
}

IRScope :: enum i32 {
	DISPATCH  = 0,
	WORKGROUP = 1,
	SIMDGROUP = 2,
	THREAD    = 3,
}

IROpcodeRow :: struct {
	name:       String,
	commutes:   Bool,
	effect:     Uint8,
	op:         Operator,
	results:    Uint8,
	least:      Uint8,
	most:       Uint8,
	typing:     Uint8,
	kinds:      Uint8,
	fixed:      Uint8,
	phase:      IRPhase,
	demand:     Uint8,
	dense:      Uint16,
	uncompared: Uint16,
	scope:      IRScope,
	stages:     Uint8,
	image:      Uint8,
	decided:    Uint8,
}

IRFastBit :: enum i32 {
	BIT_ALLOWREASSOC   = 0,
	BIT_ALLOWCONTRACT  = 1,
	BIT_ALLOWTRANSFORM = 2,
	BIT_NONANS         = 3,
	BIT_NOINFS         = 4,
	BIT_NOSIGNEDZERO   = 5,
	COUNT              = 6,
}

IRFast :: enum i32 {
	ALLOWREASSOC   = 1,
	ALLOWCONTRACT  = 2,
	ALLOWTRANSFORM = 4,
	NONANS         = 8,
	NOINFS         = 16,
	NOSIGNEDZERO   = 32,
	NONE           = 0,
}

IRSample :: enum i32 {
	COMPARED = 1,
	FETCHED  = 2,
}

IRStage :: enum i32 {
	NONE     = 0,
	VERTEX   = 1,
	FRAGMENT = 2,
	COMPUTE  = 3,
	COUNT    = 4,
}

IRContext :: enum i32 {
	VERTEXID             = 0,
	INSTANCEID           = 1,
	BASEVERTEX           = 2,
	BASEINSTANCE         = 3,
	DRAWVERTEXID         = 4,
	DRAWINSTANCEID       = 5,
	FRAGCOORD            = 6,
	FRONTFACING          = 7,
	POINTCOORD           = 8,
	PRIMITIVEID          = 9,
	VIEWPORTID           = 10,
	SAMPLEID             = 11,
	SAMPLEMASK           = 12,
	DISPATCHTHREADID     = 13,
	WORKGROUPTHREADID    = 14,
	WORKGROUPTHREADINDEX = 15,
	WORKGROUPID          = 16,
	WORKGROUPCOUNT       = 17,
	WORKGROUPSIZE        = 18,
	LANEID               = 19,
	SIMDGROUPSIZE        = 20,
	SIMDGROUPID          = 21,
	SIMDGROUPCOUNT       = 22,
	SIMDGROUPEQMASK      = 23,
	SIMDGROUPGEMASK      = 24,
	SIMDGROUPGTMASK      = 25,
	SIMDGROUPLEMASK      = 26,
	SIMDGROUPLTMASK      = 27,
	COUNT                = 28,
}

IRBuiltin :: enum i32 {
	POSITION     = 0,
	POINTSIZE    = 1,
	CLIPDISTANCE = 2,
	CULLDISTANCE = 3,
	VIEWPORTID   = 4,
	LAYER        = 5,
	DEPTH        = 6,
	SAMPLEMASK   = 7,
	COUNT        = 8,
}

IR_DISTANCE_LIMIT :: 8

IRBind :: enum i32 {
	NONE      = 0,
	ATTRIBUTE = 1,
	LOCATION  = 2,
	COLOR     = 3,
	STORAGE   = 4,
	CONSTANT  = 5,
	IMAGE     = 6,
	TEXTURE   = 7,
	SAMPLER   = 8,
	IMMEDIATE = 9,
	BUILTIN   = 10,
	HEAP      = 11,
	CONTEXT   = 12,
	COUNT     = 13,
}

IRSet :: enum i32 {
	BUFFERS    = 0,
	TEXTURES   = 1,
	SAMPLERS   = 2,
	IMMEDIATES = 3,
	NONE       = 4,
}

IRContextRow :: struct {
	name:   String,
	type:   String,
	stages: Uint8, // stages that read the context parameter, one bit per stage
}

IRBuiltinRow :: struct {
	name:   String,
	type:   String,
	length: Uint32,
	stages: Uint8, // stages that write the builtin, one bit per stage
}

IRBindRow :: struct {
	name:    String,
	inputs:  Uint8,
	outputs: Uint8,
	set:     IRSet,
	space:   Space,
	layout:  LayoutRule,
}

IRHandle :: enum i32 {
	NONE     = 0,
	BOUND    = 1,
	IMPLICIT = 2,
	EXPLICIT = 3,
	MIXED    = 4,
}

IRInterpolate :: enum i32 {
	SMOOTH         = 0,
	FLAT           = 1,
	NO_PERSPECTIVE = 2,
	COUNT          = 3,
}

IRSampling :: enum i32 {
	CENTER   = 0,
	CENTROID = 1,
	SAMPLE   = 2,
	COUNT    = 3,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_is_sampled :: proc(interpolate: IRInterpolate) -> Bool ---
}

IRSemantics :: enum i32 {
	ACQUIRE         = 2,
	RELEASE         = 4,
	ACQUIRE_RELEASE = 8,
	STORAGE         = 64,
	WORKGROUP       = 256,
	IMAGE           = 2048,
	ACQUIRES        = 10,
	RELEASES        = 12,
	ORDERS          = 14,
	MEMORY          = 2368,
}

IRWord :: enum i32 {
	VALUE       = 0,
	LITERAL     = 1,
	BLOCK       = 2,
	TARGET      = 3,
	EDGE        = 4,
	OPERATOR    = 5,
	IMAGE       = 6,
	GLOBAL      = 7,
	FUNCTION    = 8,
	CALLEE      = 9,
	NAMED       = 10,
	CONTEXT     = 11,
	EXECUTION   = 12,
	SCOPE       = 13,
	SCAN        = 14,
	DIRECTION   = 15,
	CLUSTER     = 16,
	ORDER       = 17,
	LOAD_ORDER  = 18,
	STORE_ORDER = 19,
	FENCE_ORDER = 20,
	COUNT       = 21,
}

IRScan :: enum i32 {
	REDUCE    = 0,
	INCLUSIVE = 1,
	EXCLUSIVE = 2,
}

IRDirection :: enum i32 {
	HORIZONTAL = 0,
	VERTICAL   = 1,
	DIAGONAL   = 2,
}

IR_CLUSTER_LIMIT :: 128

IRMode :: enum i32 {
	EARLY_DEPTH   = 1,
	DEPTH_GREATER = 2,
	DEPTH_LESS    = 4,
}

IRDepth :: enum i32 {
	ANY     = 0,
	GREATER = 1,
	LESS    = 2,
	COUNT   = 3,
}

IRInline :: enum i32 {
	AUTO   = 0,
	NEVER  = 1,
	ALWAYS = 2,
	COUNT  = 3,
}

IRLinkage :: enum i32 {
	INTERNAL = 0,
	EXPORT   = 1,
	IMPORT   = 2,
}

IRStorage :: enum i32 {
	CONSTANT  = 0,
	WORKGROUP = 1,
	BOUND     = 2,
}

IRFormat :: enum i32 {
	NONE         = 0,
	RGBA_F32     = 1,
	RGBA_F16     = 2,
	R_F32        = 3,
	RGBA_UNORM8  = 4,
	RGBA_SNORM8  = 5,
	RG_F32       = 6,
	RG_F16       = 7,
	R11G11B10    = 8,
	R_F16        = 9,
	RGBA_UNORM16 = 10,
	RGB10A2      = 11,
	RG_UNORM16   = 12,
	RG_UNORM8    = 13,
	R_UNORM16    = 14,
	R_UNORM8     = 15,
	RGBA_SNORM16 = 16,
	RG_SNORM16   = 17,
	RG_SNORM8    = 18,
	R_SNORM16    = 19,
	R_SNORM8     = 20,
	RGBA_I32     = 21,
	RGBA_I16     = 22,
	RGBA_I8      = 23,
	R_I32        = 24,
	RG_I32       = 25,
	RG_I16       = 26,
	RG_I8        = 27,
	R_I16        = 28,
	R_I8         = 29,
	RGBA_U32     = 30,
	RGBA_U16     = 31,
	RGBA_U8      = 32,
	R_U32        = 33,
	RGB10A2UI    = 34,
	RG_U32       = 35,
	RG_U16       = 36,
	RG_U8        = 37,
	R_U16        = 38,
	R_U8         = 39,
	COUNT        = 40,
}

IRFormatAPI :: enum i32 {
	GLSL  = 1,
	ES    = 2,
	SPIRV = 4,
	AIR   = 8,
	DXIL  = 16,
	NO_ES = 29,
	ALL   = 31,
}

IRFormatRow :: struct {
	name:     String,
	kind:     ScalarKind,
	extended: Bool,
	apis:     Uint8,
}

IRValue :: Uint32

IRValues :: struct {
	buffer: ^IRValue,
	length: Length,
}

IRTypeOf :: proc "c" (udata: rawptr, value: IRValue) -> ^Type

IR_FILE_NONE     :: 0xffffffff
IR_TEMPLATE_NONE :: 0xffffffff

// Maximum number of operands or results of one instruction.
IR_LIMIT    :: 255
IR_IMPLICIT :: 32
IR_PARAMS   :: (IR_LIMIT-1-IR_IMPLICIT)

// Maximum number of samples of a multisampled image.
IR_SAMPLE_LIMIT :: 64

IRImageOperand :: enum i32 {
	BIAS    = 1,
	LEVEL   = 2,
	GRAD    = 4,
	OFFSET  = 8,
	OFFSETS = 32,
	CLAMP   = 128,
}

IR_IMAGE_COORDINATE_LANES :: 0
IR_IMAGE_OPERAND_COUNT    :: 6

IRImageOperandRow :: struct {
	bit:        Uint32,
	operands:   Uint32,
	kinds:      Uint32,
	lanes:      Uint32,
	elements:   Uint32,
	dimensions: Uint32,
	constant:   Bool,
}

IR_OPCODE_MASK   :: 0x7fff
IR_LITERAL_SHIFT :: 15
IR_MORE          :: (1<<19)
IR_MARKS         :: 0xf8000
IR_FLAGS_SHIFT   :: 20
IR_FLAGS_MASK    :: 0x7
IR_WIDE          :: (1<<23)
IR_COUNT_SHIFT   :: 24
IR_VALUE_NONE    :: 0
IR_VALUE_LIMIT   :: 0x80000000

// The first word of an instruction.
IRInst :: struct {
	word: Uint32,
}

IRSlot :: struct {
	inst:     ^IRInst,
	location: Location,
}

IRBlock :: struct {
	insts:     IRInsts,
	continues: Uint32, // count of continue edges, stored on the body of a loop
	breaks:    Uint32, // same as continues, for break edges
	fast:      Uint8,
}

IRValueInfo :: struct {
	type: ^Type,
	def:  ^IRInst,
}

IRLiteral :: struct {
	type: ^Type,
	imm:  Uint64,
}

IROperand :: struct {
	word:    Uint32,
	high:    Uint32,
	literal: Bool,
	wide:    Bool,
}

IR_BIND_INDEX        :: 1
IR_BIND_INVARIANT    :: 2
IR_BIND_FORMAT_SHIFT :: 2

IRBinding :: struct {
	number:      Uint32,
	kind:        Uint8,
	interpolate: Uint8,
	sampling:    Uint8,
	flags:       Uint8, // SKD_IR_BIND_INDEX, SKD_IR_BIND_INVARIANT, or SKDIRFormat << 2 on images
}

IRBindCounts :: struct {
	constants:  Uint64,
	textures:   Uint64,
	samplers:   Uint64,
	immediates: Uint64,
}

IRImmediate :: struct {
	offset: Uint64,
	type:   ^Type,
}

IRCallee :: struct {
	template_id: Uint64,
	type:        ^Type,
}

IRSymbolKind :: enum i32 {
	FUNCTION = 0,
	TEMPLATE = 1,
	GLOBAL   = 2,
	ALIAS    = 3,
	COUNT    = 4,
}

IRRemapFn :: proc "c" (udata: rawptr, kind: IRSymbolKind, id: Uint32) -> Uint32

IRRemap :: struct {
	fn:    IRRemapFn,
	udata: rawptr,
}

IRSymbol :: struct {
	name:     String,
	type:     ^Type,
	linkage:  IRLinkage,
	overload: Uint32,
	file:     Uint32,
}

IRSymbolTable :: struct {
	by_name: Table,
	next:    [4]^Uint32, // same-(kind, name) chain: 0 = end, else id + 1
	buffers: [4]rawptr,
	lengths: [4]Length,
}

IRPassEffect :: enum i32 {
	CONVERGENT  = 1,
	IMPURE      = 2,
	READS       = 4,
	DEMOTES     = 8,
	WRITES      = 16,
	KILLS       = 32,
	HELPER      = 64,
	GROUP_ID    = 128,
	GROUP_COUNT = 256,
}

IRSummaryFlag :: enum i32 {
	CONST_OPS = 1,
	RETURNS   = 2,
}

// Results of a function's body, valid until the function is edited or the IDs of the module are
// renumbered.
IRSummary :: struct {
	opcodes:  [5]Uint64,
	names:    ^Uint32, // functions called, then globals named, backed by the module arena
	calls:    Length,  // functions called at the start of 'names'
	count:    Length,
	capacity: Length,
	insts:    Length,
	units:    Length,  // 1 + results + operands of each instruction
	effects:  Uint16,  // SKDIRPassEffect of the body, calls left out
	flags:    Uint8,   // SKDIRSummaryFlag
	stale:    Bool,
	epoch:    Uint32,
}

IRSummaries :: struct {
	table:  Table,
	keys:   ^^IRFunction,
	values: ^IRSummary,
}

IRFunction :: struct {
	symbol:          IRSymbol,
	values:          IRValueInfos,
	args:            IRValues, // values of the parameters
	blocks:          IRBlocks, // the body first, or none for a declaration
	inputs:          IRBindings,
	outputs:         IRBindings,
	callees:         IRCallees,
	instance:        ^Type,
	template_id:     Uint32,
	workgroup:       [3]Uint32,
	workgroup_limit: Uint32,   // bytes of workgroup memory allowed for an entry point, or 0 for no limit
	opcode:          Uint16,   // instruction a body-less function is lowered to, or NOP for none
	intrinsic:       Uint8,
	stage:           Uint8,
	scope:           Uint8,    // least uniform region a call to it is allowed in
	stages:          Uint8,    // bit per entry stage it can be called from
	modes:           Uint8,
	inlining:        Uint8,
	method:          Uint8,
	untrusted:       Uint8,
}

IRGlobal :: struct {
	symbol:  IRSymbol,
	storage: IRStorage,
	binding: IRBinding, // of a bound global
	data:    IRImms,
}

IRAlias :: struct {
	symbol: IRSymbol,
}

IRFile :: struct {
	name: String,
	path: String,
	hash: Digest,
}

IRModule :: struct {
	arena:     Arena,       // backed by skd_ir_module_init's context's system allocator
	name:      String,      // empty for a program
	imports:   IRNames,     // modules imported from
	aliases:   IRAliases,   // exported types, by exported name
	files:     IRFiles,
	functions: IRFunctions,
	templates: IRFunctions,
	globals:   IRGlobals,
	named:     Types,       // types instructions name, by number
	naming:    Table,       // named, by type
	capacity:  Length,      // the capacity of named
	types:     TypeTable,
	symbols:   IRSymbolTable,
	summaries: IRSummaries, // of each function asked for, backed by the arena
	epoch:     Uint32,      // moved when the ids of functions and globals are renumbered
}

IR_NONE_SIZE :: (2+IR_LIMIT)                // header, result, and every operand

IRInsertion :: struct {
	callees:  ^IRCallee,    // backed by scratch in an open function
	loops:    Table,        // loop bodies by block ID, backed by scratch in an open function
	frames:   ^IRFrame,     // open blocks, backed by scratch in an open function
	insts:    ^IRSlot,      // of the open blocks, backed by scratch in an open function
	allocas:  ^IRSlot,      // of the function, backed by scratch in an open function
	blocks:   ^^IRBlock,    // backed by scratch in an open function
	values:   ^IRValueInfo, // backed by scratch in an open function
	function: ^IRFunction,
	location: Location,
}

IRBuilder :: struct {
	module:        ^IRModule,
	allocator:     ^Allocator,   // The backing allocator for this builder, from the module arena
	ctx:           ^Context,     // The context for this builder
	functions:     ^^IRFunction, // the module's, backed by the module arena
	templates:     ^^IRFunction, // the module's, backed by the module arena
	globals:       ^^IRGlobal,   // the module's, backed by the module arena
	aliases:       ^IRAlias,
	insertion:     IRInsertion,
	status:        Status,       // builds are no-ops once it is not OK
	none_block:    IRBlock,
	none_function: IRFunction,
	none_global:   IRGlobal,
	none:          [257]Uint32,  // instruction returned by builds after a failure
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_opcode_blocks        :: proc(opcode: IROpcode) -> Uint32 ---
	ir_pick                 :: proc(op: Uint32, kind: ScalarKind, operands: Uint32) -> IROpcode ---
	ir_word                 :: proc(opcode: Uint32, operand: Length) -> IRWord ---
	ir_word_fits            :: proc(word: IRWord, value: Uint32) -> Bool ---
	ir_word_problem         :: proc(word: IRWord) -> String ---
	ir_is_fixed             :: proc(opcode: Uint32, operand: Length) -> Bool ---
	ir_check_typing         :: proc(types: ^IRInstTypes) -> Bool ---
	ir_is_declarable        :: proc(opcode: Uint32) -> Bool ---
	ir_takes_matrices       :: proc(opcode: Uint32) -> Bool ---
	ir_names_type           :: proc(opcode: Uint32) -> Bool ---
	ir_is_masked            :: proc(opcode: Uint32) -> Bool ---
	ir_arg_operands         :: proc(callee: ^Type, opcode: Uint32, operands: ^IRArgOperand) -> Length ---
	ir_arg_operand_type     :: proc(callee: ^Type, operand: IRArgOperand) -> ^Type ---
	ir_fits_opcode          :: proc(callee: ^Type, opcode: Uint32) -> Bool ---
	ir_is_atomic            :: proc(opcode: Uint32) -> Bool ---
	ir_is_scan              :: proc(opcode: Uint32) -> Bool ---
	ir_find_invalid_operand :: proc(opcode: Uint32, operands: IRValues) -> Length ---
	ir_identity             :: proc(opcode: Uint32, scalar: ScalarType) -> Uint64 ---
	ir_image_mask           :: proc(opcode: Uint32) -> Length ---
	ir_image_layout         :: proc(opcode: Uint32, bits: Uint32, positions: ^Length) -> Length ---
	ir_image_operand        :: proc(inst: ^IRInst, bit: IRImageOperand) -> Length ---
	ir_inst_size            :: proc(inst: ^IRInst) -> Length ---
	ir_is_constant          :: proc(function: ^IRFunction, inst: ^IRInst, index: Length) -> Bool ---
	ir_operand_def          :: proc(function: ^IRFunction, inst: ^IRInst, index: Length) -> ^IRInst ---
	ir_result_count         :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst) -> Uint32 ---
	ir_stage_name           :: proc(stage: IRStage) -> String ---
	ir_scope_name           :: proc(scope: IRScope) -> String ---
	ir_intrinsic_name       :: proc(intrinsic: IRIntrinsic) -> String ---
	ir_intrinsic_value      :: proc(intrinsic: IRIntrinsic, type: ^Type) -> Uint64 ---
	ir_stage_find           :: proc(name: String, stage: ^IRStage) -> Bool ---
	ir_context_row          :: proc(_context: IRContext) -> ^IRContextRow ---
	ir_builtin_row          :: proc(builtin: IRBuiltin) -> ^IRBuiltinRow ---
	ir_bind_row             :: proc(kind: IRBind) -> ^IRBindRow ---
	ir_format_row           :: proc(format: IRFormat) -> ^IRFormatRow ---
	ir_format_fits          :: proc(format: IRFormat, type: ^Type) -> Bool ---
	ir_context_fits         :: proc(_context: IRContext, type: ^Type) -> Bool ---
	ir_builtin_fits         :: proc(builtin: IRBuiltin, type: ^Type) -> Bool ---
	ir_bind_is_buffer       :: proc(kind: IRBind) -> Bool ---
	ir_bind_takes           :: proc(kind: IRBind, type: ^Type) -> Bool ---
	ir_global_space         :: proc(global: ^IRGlobal) -> Space ---
	ir_bind_counts          :: proc(module: ^IRModule) -> IRBindCounts ---
	ir_merge_immediates     :: proc(ctx: ^Context, items: rawptr, count: Length, stride: Length, kept: ^Length) -> Length ---
	ir_immediates           :: proc(module: ^IRModule, ctx: ^Context, members: ^^IRImmediate) -> Bool ---
	ir_immediate_member     :: proc(members: ^IRImmediate, offset: Uint64) -> Length ---
	ir_reach                :: proc(module: ^IRModule, functions: ^Bitset, globals: ^Bitset, ctx: ^Context) ---
	ir_handles              :: proc(module: ^IRModule, fn: ^IRFunction, kinds: ^Uint8, ctx: ^Context) ---
	ir_trace                :: proc(function: ^IRFunction, value: IRValue, through: ^IROpcode, count: Length) -> IRValue ---

	// Return a scratch bitset marking every value in 'fn' that contributes to an invariant vertex
	// output, or an empty bitset when 'fn' has none. Release with skd_release_scratch_bitset.
	ir_invariant_values :: proc(fn: ^IRFunction, ctx: ^Context) -> Bitset ---
	ir_handle_root      :: proc(fn: ^IRFunction, pointer: IRValue) -> IRValue ---
	ir_image_source     :: proc(fn: ^IRFunction, image: IRValue) -> ^IRInst ---
	ir_mark_sample      :: proc(fn: ^IRFunction, inst: ^IRInst, marks: ^Uint8) ---
	ir_bind_allowed     :: proc(kind: IRBind, builtin: IRBuiltin, stage: IRStage, output: Bool) -> Bool ---
	ir_bind_occupy      :: proc(ctx: ^Context, slots: ^Table, kind: IRBind, number: Uint32, type: ^Type, index: Uint32, other: ^Uint32) -> Bool ---
	ir_builtin_find     :: proc(name: String, builtin: ^IRBuiltin) -> Bool ---
	ir_bind_find        :: proc(name: String, kind: ^IRBind, builtin: ^IRBuiltin) -> Bool ---
	ir_encode           :: proc(inst: ^IRInst, opcode: Uint32, flags: Uint32, result: IRValue, operands: ^IROperand, count: Uint32) ---
	ir_inst_new         :: proc(ctx: ^Context, allocator: ^Allocator, opcode: Uint32, flags: Uint32, result: IRValue, operands: ^IROperand, count: Uint32, inst: ^^IRInst) -> Bool ---
	ir_rebuild          :: proc(module: ^IRModule, ctx: ^Context, function: ^IRFunction, slot: ^IRSlot, opcode: IROpcode, operands: ^IROperand, count: Uint32) ---
	ir_store_operand    :: proc(inst: ^IRInst, index: Length, operand: IROperand) ---
	ir_falls_through    :: proc(function: ^IRFunction, inst: ^IRInst) -> Bool ---
	ir_summary          :: proc(module: ^IRModule, fn: ^IRFunction, ctx: ^Context) -> ^IRSummary ---
	ir_edited           :: proc(module: ^IRModule, fn: ^IRFunction) ---
	ir_renumbered       :: proc(module: ^IRModule) ---
	ir_find_unset       :: proc(module: ^IRModule, fn: ^IRFunction, ctx: ^Context) -> ^IRGlobal ---
	ir_find_nonuniform  :: proc(module: ^IRModule, fn: ^IRFunction, values: ^Bitset, ctx: ^Context) ---
}

IRFlowTransfer :: proc "c" (flow: ^IRFlow, number: Uint32)

IRUse :: struct {
	number: Uint32,
	next:   Uint32, // the next use of the same value plus one, or 0
}

IRFlow :: struct {
	fn:       ^IRFunction,
	ctx:      ^Context,
	scratch:  ^Arena,
	heads:    ^Uint32,  // first use of each value plus one, or 0
	uses:     ^IRUse,   // backed by a scratch arena of the context
	insts:    ^^IRInst, // by number, backed by a scratch arena of the context
	pending:  ^Uint32,  // instructions by number, backed by a scratch arena of the context
	queued:   Bitset,
	transfer: IRFlowTransfer,
	udata:    rawptr,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_flow_init     :: proc(flow: ^IRFlow, fn: ^IRFunction, transfer: IRFlowTransfer, udata: rawptr, ctx: ^Context) ---
	ir_flow_fini     :: proc(flow: ^IRFlow) ---
	ir_flow_push     :: proc(flow: ^IRFlow, number: Uint32) ---
	ir_flow_push_all :: proc(flow: ^IRFlow) ---
	ir_flow_changed  :: proc(flow: ^IRFlow, value: IRValue) ---
	ir_flow_run      :: proc(flow: ^IRFlow) ---
}

// Values of a function marked as depending on others. A mark on a value is copied to the results of
// every instruction with it as an operand, and to the variable it is stored to.
IRSpread :: struct {
	module: ^IRModule,
	values: ^Bitset,
	flow:   IRFlow,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_spread_init               :: proc(spread: ^IRSpread, module: ^IRModule, fn: ^IRFunction, values: ^Bitset, ctx: ^Context) ---
	ir_spread_mark               :: proc(spread: ^IRSpread, value: IRValue) ---
	ir_find_symbol               :: proc(module: ^IRModule, ctx: ^Context, name: String, kind: IRSymbolKind, cursor: ^Length, id: ^Uint32) -> Bool ---
	ir_visit                     :: proc(function: ^IRFunction, block: ^IRBlock, visit: IRVisit, udata: rawptr) -> Bool ---
	ir_fast_imply                :: proc(fast: Uint32) -> Uint32 ---
	ir_block_fast                :: proc(block: ^IRBlock) -> Uint32 ---
	ir_fast_name                 :: proc(bit: IRFastBit) -> String ---
	ir_inst_erase                :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst) ---
	ir_block_erase               :: proc(module: ^IRModule, function: ^IRFunction, block: ^IRBlock) ---
	ir_module_init               :: proc(module: ^IRModule, ctx: ^Context) ---
	ir_module_reset              :: proc(module: ^IRModule, ctx: ^Context) ---
	ir_module_fini               :: proc(module: ^IRModule) ---
	ir_module_clone              :: proc(clone: ^IRModule, module: ^IRModule, ctx: ^Context) -> Status ---
	ir_module_extract            :: proc(piece: ^IRModule, module: ^IRModule, functions: Words, n_bodies: Length, ctx: ^Context) -> Status ---
	ir_strip                     :: proc(module: ^IRModule) ---
	ir_operand_type              :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst, operand: Length) -> ^Type ---
	ir_callee_type               :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst) -> ^Type ---
	ir_is_passed                 :: proc(callee: ^Type, param: Length) -> Bool ---
	ir_call_operands             :: proc(opcode: Uint32, callee: ^Type) -> Length ---
	ir_operand_want              :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst, operand: Length) -> ^Type ---
	ir_operand_literal           :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst, index: Length) -> IRLiteral ---
	ir_narrow                    :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst, operands: ^IROperand) -> Bool ---
	ir_literal_of                :: proc(type: ^Type, imm: Uint64) -> IROperand ---
	ir_literal_imm               :: proc(type: ^Type, operand: IROperand) -> Uint64 ---
	ir_is_canonical              :: proc(type: ^Type, imm: Uint64) -> Bool ---
	ir_name_type                 :: proc(module: ^IRModule, ctx: ^Context, type: ^Type, index: ^Uint32) -> Bool ---
	ir_add_globals               :: proc(module: ^IRModule, ctx: ^Context, added: ^IRGlobal, count: Length) -> Bool ---
	ir_builder_init              :: proc(builder: ^IRBuilder, module: ^IRModule, ctx: ^Context) ---
	ir_builder_finish            :: proc(builder: ^IRBuilder) -> Status ---
	ir_builder_fini              :: proc(builder: ^IRBuilder) ---
	ir_builder_locate            :: proc(builder: ^IRBuilder, location: Location) -> Location ---
	ir_builder_global            :: proc(builder: ^IRBuilder, index: Uint32) -> ^IRGlobal ---
	ir_builder_value_type        :: proc(builder: ^IRBuilder, value: IRValue) -> ^Type ---
	ir_builder_def               :: proc(builder: ^IRBuilder, value: IRValue) -> ^IRInst ---
	ir_builder_block             :: proc(builder: ^IRBuilder, block: Uint32) -> ^IRBlock ---
	ir_builder_current           :: proc(builder: ^IRBuilder) -> ^IRBlock ---
	ir_builder_backup_insertion  :: proc(builder: ^IRBuilder, insertion: ^IRInsertion) ---
	ir_builder_restore_insertion :: proc(builder: ^IRBuilder, insertion: ^IRInsertion) ---
	ir_global_declare            :: proc(builder: ^IRBuilder, name: String, type: ^Type, storage: IRStorage, linkage: IRLinkage) -> ^IRGlobal ---
	ir_constant_define           :: proc(builder: ^IRBuilder, name: String, type: ^Type, values: ^Uint64, count: Length) -> ^IRGlobal ---
	ir_global_bind               :: proc(builder: ^IRBuilder, name: String, type: ^Type, binding: IRBinding) -> ^IRGlobal ---
	ir_alias_add                 :: proc(builder: ^IRBuilder, name: String, type: ^Type, file: Uint32) ---
	ir_global_add                :: proc(builder: ^IRBuilder, from: ^IRGlobal, name: String, type: ^Type) -> ^IRGlobal ---
	ir_function_add              :: proc(builder: ^IRBuilder, from: ^IRFunction, name: String, type: ^Type, generic: Bool) -> ^IRFunction ---
	ir_function_declare          :: proc(builder: ^IRBuilder, name: String, type: ^Type, generic: Bool) -> ^IRFunction ---
	ir_function_begin            :: proc(builder: ^IRBuilder, name: String, type: ^Type, linkage: IRLinkage, generic: Bool) -> ^IRFunction ---
	ir_function_resume           :: proc(builder: ^IRBuilder, function: ^IRFunction) -> Bool ---
	ir_function_end              :: proc(builder: ^IRBuilder) -> Bool ---
	ir_block_begin               :: proc(builder: ^IRBuilder, block: Uint32) -> Bool ---
	ir_block_end                 :: proc(builder: ^IRBuilder) -> Bool ---
	ir_build                     :: proc(builder: ^IRBuilder, opcode: IROpcode, operands: ^IROperand, count: Uint32, types: ^^Type, results: Uint32) -> ^IRInst ---
	ir_build_value               :: proc(builder: ^IRBuilder, opcode: IROpcode, type: ^Type, operands: ^IROperand, count: Uint32) -> IROperand ---
	ir_build_unary               :: proc(builder: ^IRBuilder, opcode: IROpcode, type: ^Type, a: IROperand) -> IROperand ---
	ir_build_binary              :: proc(builder: ^IRBuilder, opcode: IROpcode, type: ^Type, a: IROperand, b: IROperand) -> IROperand ---
	ir_build_ternary             :: proc(builder: ^IRBuilder, opcode: IROpcode, type: ^Type, a: IROperand, b: IROperand, _c: IROperand) -> IROperand ---
	ir_build_typed               :: proc(builder: ^IRBuilder, opcode: IROpcode, type: ^Type, named: ^Type, operands: ^IROperand, count: Uint32) -> IROperand ---
	ir_build_literal             :: proc(builder: ^IRBuilder, type: ^Type, imm: Uint64) -> IROperand ---
	ir_build_stored_address      :: proc(builder: ^IRBuilder, type: ^Type, values: ^Uint64, at: ^Length) -> IROperand ---
	ir_build_folded              :: proc(builder: ^IRBuilder, type: ^Type, values: ^Uint64, at: ^Length) -> IROperand ---
	ir_build_b32                 :: proc(builder: ^IRBuilder, number: Bool) -> IROperand ---
	ir_build_b8                  :: proc(builder: ^IRBuilder, number: Bool) -> IROperand ---
	ir_build_b16                 :: proc(builder: ^IRBuilder, number: Bool) -> IROperand ---
	ir_build_i8                  :: proc(builder: ^IRBuilder, number: Sint8) -> IROperand ---
	ir_build_i16                 :: proc(builder: ^IRBuilder, number: Sint16) -> IROperand ---
	ir_build_i32                 :: proc(builder: ^IRBuilder, number: Sint32) -> IROperand ---
	ir_build_i64                 :: proc(builder: ^IRBuilder, number: Sint64) -> IROperand ---
	ir_build_u8                  :: proc(builder: ^IRBuilder, number: Uint8) -> IROperand ---
	ir_build_u16                 :: proc(builder: ^IRBuilder, number: Uint16) -> IROperand ---
	ir_build_u32                 :: proc(builder: ^IRBuilder, number: Uint32) -> IROperand ---
	ir_build_u64                 :: proc(builder: ^IRBuilder, number: Uint64) -> IROperand ---
	ir_build_f16                 :: proc(builder: ^IRBuilder, number: Float32) -> IROperand ---
	ir_build_f32                 :: proc(builder: ^IRBuilder, number: Float32) -> IROperand ---
	ir_build_number              :: proc(builder: ^IRBuilder, type: ^Type, number: Sint64) -> IROperand ---
	ir_build_convert             :: proc(builder: ^IRBuilder, value: IROperand, from: ^Type, to: ^Type) -> IROperand ---
	ir_build_template_call       :: proc(builder: ^IRBuilder, template_id: Uint32, callee: ^Type, operands: ^IROperand, count: Uint32, types: ^^Type, results: Uint32) -> ^IRInst ---
	ir_build_nested              :: proc(builder: ^IRBuilder, opcode: IROpcode, condition: IROperand, scope: IRScope) -> Uint32 ---
	ir_build_if                  :: proc(builder: ^IRBuilder, condition: IROperand, scope: IRScope) -> Uint32 ---
	ir_build_if_const            :: proc(builder: ^IRBuilder, condition: IROperand) -> Uint32 ---
	ir_build_loop_const          :: proc(builder: ^IRBuilder) -> Uint32 ---
	ir_build_loop                :: proc(builder: ^IRBuilder, scope: IRScope) -> Uint32 ---
	ir_build_branch              :: proc(builder: ^IRBuilder, fast: Uint8) -> Uint32 ---
	ir_build_terminator          :: proc(builder: ^IRBuilder, opcode: IROpcode, operands: ^IROperand, count: Uint32) ---
	ir_build_edge                :: proc(builder: ^IRBuilder, opcode: IROpcode, edge: Uint32) ---
	ir_print                     :: proc(stream: ^Stream, module: ^IRModule) ---
}

IRFeature :: struct {
	name:    String,
	payload: Bytes,
}

IRFeatures :: struct {
	buffer: ^IRFeature,
	length: Length,
}

IREditor :: struct {
	module:     ^IRModule,
	ctx:        ^Context,     // The context for this editor
	function:   ^IRFunction,
	values:     Length,
	capacity:   Length,       // blocks there is room for in the block table of the function
	infos:      ^IRValueInfo, // backed by a scratch arena of the context
	edits:      ^IREdit,      // backed by a scratch arena of the context
	status:     Status,       // edits are no-ops once it is not OK
	rewritten:  Bool,
	none_info:  IRValueInfo,
	none_block: IRBlock,
	none:       [257]Uint32,  // instruction returned by edits after a failure
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_editor_init       :: proc(editor: ^IREditor, module: ^IRModule, ctx: ^Context) ---
	ir_editor_fini       :: proc(editor: ^IREditor) ---
	ir_edit_begin        :: proc(editor: ^IREditor, function: ^IRFunction) ---
	ir_edit_end          :: proc(editor: ^IREditor) ---
	ir_edit_info         :: proc(editor: ^IREditor, value: IRValue) -> ^IRValueInfo ---
	ir_edit_type         :: proc(editor: ^IREditor, value: IRValue) -> ^Type ---
	ir_edit_operand_type :: proc(editor: ^IREditor, inst: ^IRInst, index: Length) -> ^Type ---
	ir_edit_reserve      :: proc(editor: ^IREditor, count: Length) -> IRValue ---
	ir_edit_define       :: proc(editor: ^IREditor, value: IRValue, type: ^Type, inst: ^IRInst) ---
	ir_edit_block        :: proc(editor: ^IREditor, slots: ^IRSlot, count: Length, index: ^Uint32) -> ^IRBlock ---
	ir_edit_new          :: proc(editor: ^IREditor, opcode: Uint32, flags: Uint32, result: IRValue, operands: ^IROperand, count: Uint32) -> ^IRInst ---
	ir_edit_build        :: proc(editor: ^IREditor, block: ^IRBlock, index: Length, opcode: IROpcode, types: ^^Type, results: Uint32, operands: ^IROperand, count: Uint32, values: ^IRValue) ---
	ir_edit_insert       :: proc(editor: ^IREditor, block: ^IRBlock, index: Length, opcode: IROpcode, type: ^Type, operands: ^IROperand, count: Uint32) -> IRValue ---
}

IRCopy :: struct {
	ctx:    ^Context,
	from:   ^IRModule,
	into:   ^IRModule,
	types:  ^TypeCloner,
	prefix: String,
	remap:  IRRemap,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_compact   :: proc(ctx: ^Context, function: ^IRFunction, scratch: ^Allocator) ---
	ir_copy_make :: proc(ctx: ^Context, from: ^IRModule, into: ^IRModule, types: ^TypeCloner) -> IRCopy ---
	ir_copy_body :: proc(copy: ^IRCopy, fn: ^IRFunction, source: ^IRFunction) ---
	ir_widen     :: proc(module: ^IRModule, ctx: ^Context) ---
}

VM_TRACE :: 32
VM_TYPES :: 6

VMFaults :: Uint32

VMFault :: enum i32 {
	UNSPECIFIED = 0,
	DIVZERO     = 1,
	OVERFLOW    = 2,
	SHIFT       = 3,
	CLAMP       = 4,
	BITFIELD    = 5,
	CONVERSION  = 6,
	INDEX       = 7,
	UNINIT      = 8,
	NNAN        = 9,
	NINF        = 10,
	STEPS       = 11,
	ILLEGAL     = 12,
	STACK       = 13,
	ENDLESS     = 14,
}

VM_FAMILY_SLOTS_INT   :: 16
VM_FAMILY_SLOTS_BOOL  :: 12
VM_FAMILY_SLOTS_FLOAT :: 8

VMOpcode :: enum i32 {
	ILLEGAL            = 0,
	TRAP               = 1,
	HALT               = 2,
	JUMP               = 3,
	JUMP_BACK          = 4,
	JUMP_IFNOT         = 5,
	JUMP_IF            = 6,
	CALL               = 7,
	ENTER              = 8,
	RET                = 9,
	LEA                = 10,
	LEA_INDEX          = 11,
	ALLOCA             = 12,
	UNDEF              = 13,
	STORE_UNDEF        = 14,
	DEFINED            = 15,
	PRODUCT_F16        = 16,
	PRODUCT_F32        = 17,
	MOVE               = 18,
	MOVE_LAST          = 22,
	EXTRACT            = 23,
	EXTRACT_LAST       = 27,
	INSERT             = 28,
	INSERT_LAST        = 32,
	LOAD               = 33,
	LOAD_LAST          = 37,
	STORE              = 38,
	STORE_LAST         = 42,
	MOVE_BLOCK         = 43,
	MOVE_BLOCK_LAST    = 47,
	LOAD_BLOCK         = 48,
	LOAD_BLOCK_LAST    = 52,
	STORE_BLOCK        = 53,
	STORE_BLOCK_LAST   = 57,
	MOVE_IMM           = 58,
	MOVE_IMM_LAST      = 61,
	SELECT             = 62,
	SELECT_LAST        = 65,
	INDEX              = 66,
	INDEX_LAST         = 69,
	SPLAT              = 70,
	SPLAT_LAST         = 81,
	IADD               = 82,
	IADD_LAST          = 97,
	FADD               = 98,
	FADD_LAST          = 105,
	ISUB               = 106,
	ISUB_LAST          = 121,
	FSUB               = 122,
	FSUB_LAST          = 129,
	IMUL               = 130,
	IMUL_LAST          = 145,
	FMUL               = 146,
	FMUL_LAST          = 153,
	IDIV               = 154,
	IDIV_LAST          = 169,
	UDIV               = 170,
	UDIV_LAST          = 185,
	FDIV               = 186,
	FDIV_LAST          = 193,
	IREM               = 194,
	IREM_LAST          = 209,
	UREM               = 210,
	UREM_LAST          = 225,
	FREM               = 226,
	FREM_LAST          = 233,
	INEG               = 234,
	INEG_LAST          = 249,
	FNEG               = 250,
	FNEG_LAST          = 257,
	IMIN               = 258,
	IMIN_LAST          = 273,
	UMIN               = 274,
	UMIN_LAST          = 289,
	FMIN               = 290,
	FMIN_LAST          = 297,
	IMAX               = 298,
	IMAX_LAST          = 313,
	UMAX               = 314,
	UMAX_LAST          = 329,
	FMAX               = 330,
	FMAX_LAST          = 337,
	FABS               = 338,
	FABS_LAST          = 345,
	FSIGN              = 346,
	FSIGN_LAST         = 353,
	FFLOOR             = 354,
	FFLOOR_LAST        = 361,
	FTRUNC             = 362,
	FTRUNC_LAST        = 369,
	IABS               = 370,
	IABS_LAST          = 385,
	FCANONICALIZE      = 386,
	FCANONICALIZE_LAST = 393,
	FROUND             = 394,
	FROUND_LAST        = 401,
	FCEIL              = 402,
	FCEIL_LAST         = 409,
	FFRACT             = 410,
	FFRACT_LAST        = 417,
	ISIGN              = 418,
	ISIGN_LAST         = 433,
	FSQRT              = 434,
	FSQRT_LAST         = 441,
	FCLAMP             = 442,
	FCLAMP_LAST        = 449,
	UCLAMP             = 450,
	UCLAMP_LAST        = 465,
	ICLAMP             = 466,
	ICLAMP_LAST        = 481,
	FLDEXP             = 482,
	FLDEXP_LAST        = 489,
	ILSB               = 490,
	ILSB_LAST          = 505,
	IMSB               = 506,
	IMSB_LAST          = 521,
	UMSB               = 522,
	UMSB_LAST          = 537,
	BCOUNT             = 538,
	BCOUNT_LAST        = 553,
	BREV               = 554,
	BREV_LAST          = 569,
	ICLZ               = 570,
	ICLZ_LAST          = 585,
	ICTZ               = 586,
	ICTZ_LAST          = 601,
	IROTATE            = 602,
	IROTATE_LAST       = 617,
	IADDSAT            = 618,
	IADDSAT_LAST       = 633,
	UADDSAT            = 634,
	UADDSAT_LAST       = 649,
	ISUBSAT            = 650,
	ISUBSAT_LAST       = 665,
	USUBSAT            = 666,
	USUBSAT_LAST       = 681,
	IABSDIFF           = 682,
	IABSDIFF_LAST      = 697,
	UABSDIFF           = 698,
	UABSDIFF_LAST      = 713,
	IHADD              = 714,
	IHADD_LAST         = 729,
	UHADD              = 730,
	UHADD_LAST         = 745,
	IRHADD             = 746,
	IRHADD_LAST        = 761,
	URHADD             = 762,
	URHADD_LAST        = 777,
	IMULHI             = 778,
	IMULHI_LAST        = 793,
	UMULHI             = 794,
	UMULHI_LAST        = 809,
	IMADHI             = 810,
	IMADHI_LAST        = 825,
	UMADHI             = 826,
	UMADHI_LAST        = 841,
	IMAD               = 842,
	IMAD_LAST          = 857,
	IADDC              = 858,
	IADDC_LAST         = 873,
	ISUBB              = 874,
	ISUBB_LAST         = 889,
	FMA                = 890,
	FMA_LAST           = 897,
	FSTEP              = 898,
	FSTEP_LAST         = 905,
	FRSQRT             = 906,
	FRSQRT_LAST        = 913,
	FSIN               = 914,
	FSIN_LAST          = 921,
	FCOS               = 922,
	FCOS_LAST          = 929,
	FTAN               = 930,
	FTAN_LAST          = 937,
	FASIN              = 938,
	FASIN_LAST         = 945,
	FACOS              = 946,
	FACOS_LAST         = 953,
	FATAN              = 954,
	FATAN_LAST         = 961,
	FSINH              = 962,
	FSINH_LAST         = 969,
	FCOSH              = 970,
	FCOSH_LAST         = 977,
	FTANH              = 978,
	FTANH_LAST         = 985,
	FASINH             = 986,
	FASINH_LAST        = 993,
	FACOSH             = 994,
	FACOSH_LAST        = 1001,
	FATANH             = 1002,
	FATANH_LAST        = 1009,
	FATAN2             = 1010,
	FATAN2_LAST        = 1017,
	FSINPI             = 1018,
	FSINPI_LAST        = 1025,
	FCOSPI             = 1026,
	FCOSPI_LAST        = 1033,
	FTANPI             = 1034,
	FTANPI_LAST        = 1041,
	FPOW               = 1042,
	FPOW_LAST          = 1049,
	FEXP               = 1050,
	FEXP_LAST          = 1057,
	FLOG               = 1058,
	FLOG_LAST          = 1065,
	FEXP2              = 1066,
	FEXP2_LAST         = 1073,
	FLOG2              = 1074,
	FLOG2_LAST         = 1081,
	FEXP10             = 1082,
	FEXP10_LAST        = 1089,
	FLOG10             = 1090,
	FLOG10_LAST        = 1097,
	IDOT               = 1098,
	IDOT_LAST          = 1113,
	FDOT               = 1114,
	FDOT_LAST          = 1121,
	DPDX               = 1122,
	DPDX_LAST          = 1129,
	ISNAN              = 1130,
	ISNAN_LAST         = 1137,
	ISINF              = 1138,
	ISINF_LAST         = 1145,
	ISFINITE           = 1146,
	ISFINITE_LAST      = 1153,
	ISNORMAL           = 1154,
	ISNORMAL_LAST      = 1161,
	BAND               = 1162,
	BAND_LAST          = 1177,
	BOR                = 1178,
	BOR_LAST           = 1193,
	BXOR               = 1194,
	BXOR_LAST          = 1209,
	BNOT               = 1210,
	BNOT_LAST          = 1225,
	ISHL               = 1226,
	ISHL_LAST          = 1241,
	ISHR               = 1242,
	ISHR_LAST          = 1257,
	USHR               = 1258,
	USHR_LAST          = 1273,
	BFI                = 1274,
	BFI_LAST           = 1289,
	IBFE               = 1290,
	IBFE_LAST          = 1305,
	UBFE               = 1306,
	UBFE_LAST          = 1321,
	IEQ                = 1322,
	IEQ_LAST           = 1337,
	FEQ                = 1338,
	FEQ_LAST           = 1345,
	BEQ                = 1346,
	BEQ_LAST           = 1357,
	INE                = 1358,
	INE_LAST           = 1373,
	FNE                = 1374,
	FNE_LAST           = 1381,
	BNE                = 1382,
	BNE_LAST           = 1393,
	ILT                = 1394,
	ILT_LAST           = 1409,
	ULT                = 1410,
	ULT_LAST           = 1425,
	FLT                = 1426,
	FLT_LAST           = 1433,
	ILEQ               = 1434,
	ILEQ_LAST          = 1449,
	ULEQ               = 1450,
	ULEQ_LAST          = 1465,
	FLEQ               = 1466,
	FLEQ_LAST          = 1473,
	IGT                = 1474,
	IGT_LAST           = 1489,
	UGT                = 1490,
	UGT_LAST           = 1505,
	FGT                = 1506,
	FGT_LAST           = 1513,
	IGEQ               = 1514,
	IGEQ_LAST          = 1529,
	UGEQ               = 1530,
	UGEQ_LAST          = 1545,
	FGEQ               = 1546,
	FGEQ_LAST          = 1553,
	LAND               = 1554,
	LAND_LAST          = 1565,
	LOR                = 1566,
	LOR_LAST           = 1577,
	LNOT               = 1578,
	LNOT_LAST          = 1589,
	ANY                = 1590,
	ANY_LAST           = 1601,
	ALL                = 1602,
	ALL_LAST           = 1613,
	CONVERT            = 1614,
	CONVERT_LAST       = 1821,
	COUNT              = 1822,
}

VMSnapshot :: struct {
	ip:      Uint64,
	sp:      Uint64,
	power:   Uint64,
	left:    Uint64,
	witness: Uint64,
	stack:   [4096]Uint8,
}

VM :: struct {
	memory:      Bytes,
	initialized: Bitset,
	from:        ^Uint32,
	sp:          ^Uint8,
	fp:          ^Uint8,
	lr:          Uint64,
	index:       Uint64,
	steps:       Uint64,
	stack_limit: Uint64,
	faults:      Uint32,
	frames:      Uint32,
	unchecked:   Uint32,
	trace:       [32]Uint32,
	status:      Status,
	escaped:     Bool,
	snapshot:    VMSnapshot,
}

VMHeader :: struct {
	image:     Uint64,
	rodata:    Uint64,
	origin:    Uint64,
	functions: Uint64,
	lines:     Uint64,
}

VMProduct :: proc "c" (dims: Uint32, out: rawptr, left: rawptr, right: rawptr)
VMKernel  :: proc "c" (fast: Uint32, out: rawptr, a: rawptr, b: rawptr, _c: rawptr, d: rawptr) -> VMFaults

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	vm_init       :: proc(vm: ^VM, memory: Bytes, initialized: Bitset, steps: Uint64) ---
	vm_run        :: proc(vm: ^VM, entry: Uint64) -> Status ---
	vm_fault_text :: proc(faults: VMFaults) -> String ---
	vm_kernel     :: proc(opcode: IROpcode) -> Uint32 ---
	vm_load_value :: proc(vm: ^VM, type: ^Type, at: ^Uint8, values: ^Uint64, i: ^Length) -> Bool ---
}

VMOptions :: struct {
	memory:  Length,   // size of the VM address space in bytes, holding code, globals, and stack
	checked: Bool,     // track initialized bytes and fault on reads from uninitialized memory
	locate:  IRLocate, // maps IR source locations to diagnostics when reporting VM faults
}

VMLoader :: struct {
	ctx:            ^Context,
	arena:          Arena,
	vm:             VM,
	locate:         IRLocate,
	memory:         Length,
	checked:        Bool,
	image_end:      Uint64,
	line_starts:    ^Uint32,
	line_locations: ^Location,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	vm_default_options :: proc() -> VMOptions ---
	vm_loader_init     :: proc(options: ^VMOptions, loader: ^VMLoader, ctx: ^Context) ---
	vm_loader_fini     :: proc(loader: ^VMLoader) ---

	// Generate a module as VM code and load it. The entry of each function is stored in 'entries' and
	// is valid while the loader is.
	vm_loader_compile :: proc(loader: ^VMLoader, module: ^IRModule, externs: Words, entries: ^Words, from: Location) -> Status ---
	vm_loader_call    :: proc(loader: ^VMLoader, entry: Uint32, type: ^Type, args: ^Const, result: ^Const, steps: Uint64, from: Location) -> Status ---
}

EvalOptions :: struct {
	steps: Uint64, // maximum VM steps for compile-time evaluation
	vm:    VMOptions,
}

Eval :: struct {
	ctx:                ^Context,
	piece:              IRModule,
	loader:             VMLoader,
	addresses:          ^Uint32,
	steps:              Uint64,
	undefined_function: Uint32,
}

IRInstantiateOptions :: struct {
	features: IRFeatures,
	eval:     EvalOptions,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	eval_default_options           :: proc() -> EvalOptions ---
	ir_instantiate_default_options :: proc() -> IRInstantiateOptions ---
	ir_instantiate                 :: proc(options: ^IRInstantiateOptions, module: ^IRModule, ctx: ^Context) -> Status ---
	eval_init                      :: proc(options: ^EvalOptions, evaluator: ^Eval, ctx: ^Context) ---
	eval_fini                      :: proc(evaluator: ^Eval) ---
	eval_acquire                   :: proc(evaluator: ^Eval) ---
	eval_release                   :: proc(evaluator: ^Eval) ---
	eval_call                      :: proc(evaluator: ^Eval, module: ^IRModule, function: Uint32, args: ^Const, result: ^Const, from: Location) -> Status ---
}

// Arguments are defined at slot 0 of the body.
IRSite :: struct {
	block: ^IRBlock,
	index: Length,
	uses:  Uint32,
}

IRPassWalk  :: proc "c" (pass: ^IRPass)
IRPassVisit :: proc "c" (pass: ^IRPass, block: ^IRBlock)

// Base of every IR pass. It is imperative that every pass correctly counts its edits in changed or
// passes will break. When no edits are counted during a walk, the function is assumed to be
// untouched. The rewrite, tidy, and compact after the walk are then skipped. Edits made through
// skd_ir_pass_replace, skd_ir_pass_remove, and skd_ir_pass_cut are counted already. Edits made any
// other way must be counted by the pass. One count is enough for a whole transformation.
IRPass :: struct {
	module:      ^IRModule,
	ctx:         ^Context,   // The context for this pass
	function:    ^IRFunction,
	function_id: Length,
	scratch:     ^Arena,     // the function being walked, in a scratch arena of the context
	replace:     ^IROperand, // one per value of the function, a scratch vec of the context
	values:      Length,     // value count of the function when the walk began
	changed:     Length,     // count of edits during every walk so far
	drop_undefs: Bool,       // drop undefs nothing reads as the function is written again
	concrete:    Bool,
	editor:      IREditor,
	loop:        ^IRInst,    // innermost loop around the walk
	exits:       IRInsts,    // PHIs after that loop
	stack:       Stack,      // of the pass, released when it ends
	effects:     ^Uint16,
	order:       ^Uint32,
	wants:       ^Uint64,    // opcodes the walk rewrites, or null for all of them
	sites:       ^IRSite,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_pass_init           :: proc(pass: ^IRPass, module: ^IRModule, ctx: ^Context) ---
	ir_pass_fini           :: proc(pass: ^IRPass) ---
	ir_pass_run_function   :: proc(pass: ^IRPass, function: ^IRFunction, walk: IRPassWalk) ---
	ir_pass_run            :: proc(pass: ^IRPass, walk: IRPassWalk) ---
	ir_pass_each_block     :: proc(pass: ^IRPass, block: ^IRBlock, visit: IRPassVisit) ---
	ir_pass_each           :: proc(pass: ^IRPass, visit: proc "c" (pass: ^IRPass, block: ^IRBlock, at: Length)) ---
	ir_pass_new_inst       :: proc(pass: ^IRPass, opcode: Uint32, flags: Uint32, result: IRValue, operands: ^IROperand, count: Uint32, location: Location) -> IRSlot ---
	ir_pass_new_value      :: proc(pass: ^IRPass, opcode: Uint32, type: ^Type, operands: ^IROperand, count: Uint32, location: Location) -> IRSlot ---
	ir_pass_new_arm        :: proc(pass: ^IRPass, fast: Uint8, slots: ^IRSlot, count: Length) -> Uint32 ---
	ir_pass_replace        :: proc(pass: ^IRPass, value: IRValue, with: IROperand) ---
	ir_pass_remove         :: proc(pass: ^IRPass, inst: ^IRInst, with: IROperand) ---
	ir_pass_rewrite        :: proc(pass: ^IRPass, slot: ^IRSlot) ---
	ir_pass_detach         :: proc(pass: ^IRPass, block: ^IRBlock) ---
	ir_pass_cut            :: proc(pass: ^IRPass, block: ^IRBlock, at: Length) ---
	ir_pass_store          :: proc(pass: ^IRPass, block: ^IRBlock, out: ^IRSlot, changed: Bool) ---
	ir_pass_prune_incoming :: proc(pass: ^IRPass, branch: ^IRInst, phis: ^IRSlot, count: Length) ---
	ir_pass_effects        :: proc(pass: ^IRPass) -> Uint16 ---
	ir_pass_sites          :: proc(pass: ^IRPass) -> ^IRSite ---
	ir_pass_effect_of      :: proc(effects: ^Uint16, inst: ^IRInst) -> Uint16 ---
	ir_pass_generic        :: proc(pass: ^IRPass, inst: ^IRInst) -> Bool ---
	ir_pass_add_params     :: proc(pass: ^IRPass, types: ^^Type, count: Length) -> IRValue ---
}

OptBit :: enum i32 {
	DCE     = 0,
	DSE     = 1,
	RLE     = 2,
	CSE     = 3,
	MEM2REG = 4,
	FOLD    = 5,
	ALGEBRA = 6,
	INLINE  = 7,
	SROA    = 8,
	NARROW  = 9,
	IFCONV  = 10,
	INVERT  = 11,
	BITS    = 12,
}

OptFlags :: bit_set[OptBit; i32]
_OPT_ALL :: OptFlags {.DCE, .DSE, .RLE, .CSE, .MEM2REG, .FOLD, .ALGEBRA, .INLINE, .SROA, .NARROW, .IFCONV, .INVERT, .BITS}

OptStats :: struct {
	dce:     Length, // instructions, functions and globals removed as dead
	dse:     Length, // stores removed as dead
	rle:     Length, // loads replaced by a value already known
	cse:     Length, // instructions replaced by an equal earlier one
	mem2reg: Length, // locals promoted to SSA values
	fold:    Length, // instructions folded into constants
	algebra: Length, // instructions rewritten into simpler ones
	inlined: Length, // calls replaced by the body of the callee
	sroa:    Length, // aggregates split into a value per leaf
	narrow:  Length, // loads narrowed to the part that is read
	ifconv:  Length, // ifs replaced by selects
	invert:  Length, // loops turned into guarded loops that test at the bottom
	bits:    Length, // operations bypassed and operands zeroed for bits nothing reads
}

OptOptions :: struct {
	flags: OptFlags,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	opt_default_options :: proc() -> OptOptions ---
	opt_name            :: proc(pass: Uint32) -> String ---
	opt                 :: proc(options: ^OptOptions, module: ^IRModule, stats: ^OptStats, ctx: ^Context) -> Status ---
}

GenExtension :: enum i32 {
	NONE                = 0,
	EXPLICIT_TYPES      = 1,
	INT64               = 2,
	NV_SHADER5          = 3,
	AMD_INT16           = 4,
	AMD_HALF_FLOAT      = 5,
	SUBGROUP            = 6,
	BINDLESS            = 7,
	SPARSE              = 8,
	CLAMP               = 9,
	SHADOW_LOD          = 10,
	FORMATTED           = 11,
	NOPERSPECTIVE       = 12,
	GPU_SHADER5         = 13,
	DUAL_SOURCE         = 14,
	DEMOTE              = 15,
	FUNCTIONS2          = 16,
	TRINARY             = 17,
	IDOT                = 18,
	MIXDOT              = 19,
	PRESERVE            = 20,
	DRAW                = 21,
	CONTROLS2           = 22,
	STORAGE16           = 23,
	UNIFORM16           = 24,
	INPUT_OUTPUT16      = 25,
	STORAGE8            = 26,
	UNIFORM8            = 27,
	PUSH_CONSTANT16     = 28,
	PUSH_CONSTANT8      = 29,
	STORAGE_CLASS       = 30,
	DESCRIPTOR_HEAP     = 31,
	UNTYPED_POINTERS    = 32,
	NON_UNIFORM         = 33,
	DESCRIPTOR_ARRAY    = 34,
	SAMPLED_INDEXING    = 35,
	STORAGE_INDEXING    = 36,
	BALLOT              = 37,
	DERIVATIVE          = 38,
	QUERY               = 39,
	SUBGROUP_VOTE       = 40,
	SUBGROUP_BALLOT     = 41,
	SUBGROUP_SHUFFLE    = 42,
	SUBGROUP_RELATIVE   = 43,
	SUBGROUP_ARITHMETIC = 44,
	SUBGROUP_CLUSTERED  = 45,
	SUBGROUP_QUAD       = 46,
	SUBGROUP_ROTATE     = 47,
	ATOMIC_INT64        = 48,
	ATOMIC_FLOAT_ADD    = 49,
	ATOMIC_FLOAT_MINMAX = 50,
	IMAGE_ATOMIC        = 51,
	SUBGROUP_INT8       = 52,
	SUBGROUP_INT16      = 53,
	SUBGROUP_INT64      = 54,
	SUBGROUP_FLOAT16    = 55,
	GEOMETRY            = 56,
	VIEWPORTS           = 57,
	VIEWPORT_LAYER      = 58,
	CLIP_DISTANCE       = 59,
	CULL_DISTANCE       = 60,
	SAMPLE_RATE         = 61,
	SAMPLE_MASK         = 62,
	SAMPLE_INTERPOLATE  = 63,
	CONSERVATIVE_DEPTH  = 64,
	REPLICATED          = 65,
	CONSTANT_DATA       = 66,
	COUNT               = 67,
}

LowerBit :: enum i32 {
	BIT_IDOT         = 0,
	BIT_POWI         = 1,
	BIT_CLASSIFY     = 2,
	BIT_REDUCE       = 3,
	BIT_CLAMP        = 4,
	BIT_SIGN         = 5,
	BIT_ISIGN        = 6,
	BIT_IABS         = 7,
	BIT_POW          = 8,
	BIT_EXP          = 9,
	BIT_LOG          = 10,
	BIT_ATAN2        = 11,
	BIT_HYPERBOLIC   = 12,
	BIT_LDEXP        = 13,
	BIT_LENGTH       = 14,
	BIT_NORMALIZE    = 15,
	BIT_CROSS        = 16,
	BIT_SMOOTHSTEP   = 17,
	BIT_REFLECT      = 18,
	BIT_DISTANCE     = 19,
	BIT_FACEFORWARD  = 20,
	BIT_REFRACT      = 21,
	BIT_DETERMINANT  = 22,
	BIT_INVERSE      = 23,
	BIT_MIX          = 24,
	BIT_STEP         = 25,
	BIT_IREM         = 26,
	BIT_FREM         = 27,
	BIT_ANGLES       = 28,
	BIT_SATURATE     = 29,
	BIT_DECIMAL      = 30,
	BIT_PI           = 31,
	BIT_SINCOS       = 32,
	BIT_NEXTAFTER    = 33,
	BIT_ILOGB        = 34,
	BIT_MODF         = 35,
	BIT_FREXP        = 36,
	BIT_TRINARY      = 37,
	BIT_NANS         = 38,
	BIT_NARROW       = 39,
	BIT_WIDTHS       = 40,
	BIT_FINDWIDTHS   = 41,
	BIT_CARRIES      = 42,
	BIT_EXTENDED     = 43,
	BIT_ZEROS        = 44,
	BIT_LEADING      = 45,
	BIT_LEADING64    = 46,
	BIT_TRAILING     = 47,
	BIT_TRAILING64   = 48,
	BIT_UNSIGNED     = 49,
	BIT_FINDLSB      = 50,
	BIT_FINDMSB      = 51,
	BIT_ROTATE       = 52,
	BIT_SATURATING   = 53,
	BIT_MADSAT       = 54,
	BIT_ABSDIFF      = 55,
	BIT_HALVING      = 56,
	BIT_MULHI        = 57,
	BIT_MUL24        = 58,
	BIT_MAD          = 59,
	BIT_FINENESS     = 60,
	BIT_FWIDTH       = 61,
	BIT_NORMS        = 62,
	BIT_PACKS        = 63,
	BIT_SNORMS       = 64,
	BIT_PACK8        = 65,
	BIT_HALF         = 66,
	BIT_HALFBITS     = 67,
	BIT_HALVES       = 68,
	BIT_DOTS         = 69,
	BIT_HALFDOT      = 70,
	BIT_MSAD         = 71,
	BIT_NURI         = 72,
	BIT_ATOMICLOAD   = 73,
	BIT_ATOMICSTORE  = 74,
	BIT_ATOMICSUB    = 75,
	BIT_SIMDROTATE   = 76,
	BIT_SIMDSHUFFLES = 77,
	BIT_SIMDBALLOTS  = 78,
	BIT_SIMDCOUNTS   = 79,
	BIT_SIMDPREFIX   = 80,
	BIT_SIMDLOGICAL  = 81,
	BIT_SIMDCLUSTERS = 82,
	BIT_SIMDSCANS    = 83,
	BIT_SIMDWIDE     = 84,
	BIT_SIMDEQUAL    = 85,
	BIT_SIMDMASKS    = 86,
	BIT_SIMDGROUPS   = 87,
	BIT_SPILL        = 88,
	BIT_COLUMNS      = 89,
	BIT_PRODUCTS     = 90,
	BIT_HEAPS        = 91,
	BIT_LAYERS       = 92,
	BIT_CUBES        = 93,
	BIT_DEMOTE       = 94,
	BIT_KILL         = 95,
	BIT_RANGES       = 96,
	BIT_BASEVERTEX   = 97,
	BIT_BASEINSTANCE = 98,
	BIT_POINTCOORD   = 99,
	BIT_ZEROSIZE     = 100,
	COUNT            = 101,
}

LowerFlags :: struct {
	words: [2]Uint64,
}

GenAPI :: enum i32 {
	NONE = 0,
	GL   = 1,
	VK   = 2,
}

GenEnvironment :: struct {
	missing: LowerFlags,
	native:  LowerFlags,
	api:     GenAPI,
}

GenOptions :: struct {
	target:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 String,
	entry:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  String,
	environment:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            String,
	version:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                Uint32,
	es:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     Bool,
	math_override:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          Bool,
	math_flags:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             Uint32,
	opt:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    OptFlags,
	origin:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 Uint64,
	externs:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                Words,
	vk_combined_image_samplers, vk_descriptor_heap, vk_maintenance8, vk_maintenance9, vk_shader_integer_dot_product, vk_shader_integer_functions2, vk_shader_trinary_minmax, vk_shader_mixed_float_dot_product, vk_shader_float_controls2, vk_signed_zero_inf_nan_preserve, vk_shader_atomic_float, vk_shader_atomic_float2, vk_shader_atomic_int64, vk_shader_subgroup_rotate, vk_scalar_block_layout, vk_uniform_buffer_standard_layout, vk_shader_replicated_composites, vk_shader_constant_data, gl_demote_to_helper_invocation, gl_integer_dot_product, gl_shader_integer_functions2, gl_shader_trinary_minmax, gl_shader_atomic_float, gl_shader_atomic_float2, gl_shader_atomic_int64, gl_shader_subgroup_rotate, gl_arb_gpu_shader_int64, gl_nv_gpu_shader5, gl_amd_gpu_shader_int16, gl_amd_gpu_shader_half_float: Bool,
	gl_quirk_unpack_unorm4x8:                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               Bool,
}

LowerPlace :: struct {
	block: ^IRBlock,
	index: Length,
}

Lower :: struct {
	pass:  IRPass,
	flags: LowerFlags,
	at:    LowerPlace,
	slot:  ^IRSlot,
	type:  ^Type, // of the result of the instruction rewritten
}

GenEnter :: proc "c" (udata: rawptr, fn: ^IRFunction)
GenVisit :: proc "c" (udata: rawptr, inst: ^IRInst)

Generator :: struct {
	module:   ^IRModule,
	options:  ^GenOptions,
	stream:   ^Stream,
	ctx:      ^Context,
	entry:    ^IRFunction,
	function: ^IRFunction, // function being written
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	generator_find_entry :: proc(generator: ^Generator, target: String, status: Status) ---
	gen_default_options  :: proc() -> GenOptions ---
	gen_math             :: proc(options: ^GenOptions, fast: Uint32) -> Uint32 ---
	gen_execute          :: proc(generator: ^Generator, size: Length, base: Generator, execute: Execute) -> Status ---
	gen_check            :: proc(generator: ^Generator, fn: ^IRFunction) ---
	gen_check_scope      :: proc(generator: ^Generator, scope: Uint32, status: Status) ---
	gen_is_constant      :: proc(inst: ^IRInst, constants: ^Bool) -> Bool ---
	gen_buffer_layout    :: proc(contents: ^Type) -> LayoutRule ---
	gen_layout_name      :: proc(rule: LayoutRule) -> String ---
	gen_check_gl_buffer  :: proc(generator: ^Generator, bind: IRBind, type: ^Type) -> LayoutRule ---
	gen_check_gl_texels  :: proc(generator: ^Generator, samples: ^Uint8, status: Status) ---
	gen_check_format     :: proc(generator: ^Generator, format: IRFormat, api: Uint8, api_name: String, atomic: Bool, status: Status) ---
	gen_walk             :: proc(generator: ^Generator, samples: ^Uint8, enter: GenEnter, visit: GenVisit, udata: rawptr) ---
	gen                  :: proc(options: ^GenOptions, module: ^IRModule, stream: ^Stream, ctx: ^Context) -> Status ---
	gen_lower            :: proc(options: ^GenOptions, module: ^IRModule, ctx: ^Context) -> Status ---

	// Internal VM code generator called by skd_vm_loader. VM bytecode is only trusted when built in
	// process, so the VM is not exposed in SKD_GEN_TARGETS; keeping it separate also lets tools that
	// only evaluate const fns (skd-link, bto-lsp) omit the GPU backends via --gc-sections.
	gen_for_vm :: proc(options: ^GenOptions, module: ^IRModule, stream: ^Stream, ctx: ^Context) -> Status ---
}

LLVMBCGen :: struct {}

LLVMBCValues :: struct {
	buffer: ^Uint64,
	length: Length,
}

LLVMBCVersion :: enum i32 {
	LLVM37 = 0,
	LLVM13 = 1,
}

LLVMBCAttribute :: enum i32 {
	NONE         = 0,
	NOUNWIND     = 1,
	READNONE     = 2,
	READONLY     = 4,
	WILLRETURN   = 8,
	ARGMEMONLY   = 16,
	CONVERGENT   = 32,
	NODUPLICATE  = 64,
	NOINLINE     = 128,
	ALWAYSINLINE = 256,
}

LLVMBCAtomic :: enum i32 {
	XCHG = 0,
	ADD  = 1,
	SUB  = 2,
	AND  = 3,
	NAND = 4,
	OR   = 5,
	XOR  = 6,
	MAX  = 7,
	MIN  = 8,
	UMAX = 9,
	UMIN = 10,
}

LLVMBCCast :: enum i32 {
	TRUNC    = 0,
	ZEXT     = 1,
	SEXT     = 2,
	FPTOUI   = 3,
	FPTOSI   = 4,
	UITOFP   = 5,
	SITOFP   = 6,
	FPTRUNC  = 7,
	FPEXT    = 8,
	PTRTOINT = 9,
	INTTOPTR = 10,
	BITCAST  = 11,
}

LLVMBCFlag :: enum i32 {
	SPLIT_AGGREGATES = 1, // struct and array values are split into parts
	ZERO_UNDEF       = 2, // undef is written as zero
	HIDDEN_CONTEXTS  = 4, // context parameters are passed as hidden parameters
	HIDDEN_GLOBALS   = 8, // bound globals are passed as hidden parameters
}

LLVMBCAddress :: struct {
	base:     Uint64,
	offset:   Uint64,
	_dynamic: Uint64,
	align:    Uint64,
	global:   Uint32,
}

LLVMBCPrepare       :: proc "c" (udata: rawptr, function: ^IRFunction)
LLVMBCLowerArgument :: proc "c" (udata: rawptr, binding: IRBinding, type: ^Type, value: IRValue) -> Uint64
LLVMBCBind          :: proc "c" (udata: rawptr, global: Uint32, type: ^Type, value: IRValue) -> Uint64
LLVMBCLowerReturn   :: proc "c" (udata: rawptr, inst: ^IRInst) -> Uint64
LLVMBCTranslate     :: proc "c" (udata: rawptr, inst: ^IRInst) -> Uint64
LLVMBCLowerResource :: proc "c" (udata: rawptr, type: ^Type) -> Uint32
LLVMBCLowerBuffer   :: proc "c" (udata: rawptr, address: ^LLVMBCAddress, offset: Uint64, scalar: ScalarType, lanes: Uint32, stored: Uint64) -> Uint64
LLVMBCRun           :: proc "c" (udata: rawptr, gen: ^LLVMBCGen, entry: ^IRFunction)

LLVMBCTarget :: struct {
	name:           String,
	version:        LLVMBCVersion,
	index_bits:     Uint32,
	address_spaces: ^Uint8,
	flags:          Uint64,
	prepare:        LLVMBCPrepare,       // prepares per-function state before translation
	lower_argument: LLVMBCLowerArgument, // reads a builtin or a parameter binding of the entry
	bind:           LLVMBCBind,          // binds a bound global to a value in the target
	lower_return:   LLVMBCLowerReturn,   // writes the outputs of the entry at a return
	translate:      LLVMBCTranslate,     // translates an instruction, or 0 for the shared form
	lower_resource: LLVMBCLowerResource, // lowers an image or sampler type, or 0 for the shared
	lower_buffer:   LLVMBCLowerBuffer,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	llvmbc_generate           :: proc(base: Generator, target: ^LLVMBCTarget, run: LLVMBCRun, udata: rawptr) ---
	llvmbc_translate          :: proc(gen: ^LLVMBCGen, result: Uint32) ---
	llvmbc_lower              :: proc(gen: ^LLVMBCGen, type: ^Type) -> Uint32 ---
	llvmbc_void               :: proc(gen: ^LLVMBCGen) -> Uint32 ---
	llvmbc_function           :: proc(gen: ^LLVMBCGen) -> ^IRFunction ---
	llvmbc_declares           :: proc(gen: ^LLVMBCGen, global: Uint32) -> Bool ---
	llvmbc_address            :: proc(gen: ^LLVMBCGen, inst: ^IRInst, index: Length) -> ^LLVMBCAddress ---
	llvmbc_index_add          :: proc(gen: ^LLVMBCGen, _dynamic: Uint64, constant: Uint64) -> Uint64 ---
	llvmbc_buffer_pointer     :: proc(gen: ^LLVMBCGen, address: ^LLVMBCAddress, offset: Uint64, type: Uint32) -> Uint64 ---
	llvmbc_argument           :: proc(gen: ^LLVMBCGen, type: Uint32) -> Uint64 ---
	llvmbc_value              :: proc(gen: ^LLVMBCGen, inst: ^IRInst, index: Length) -> Uint64 ---
	llvmbc_splat              :: proc(gen: ^LLVMBCGen, ref: Uint64, type: Uint32, lanes: Uint32) -> Uint64 ---
	llvmbc_spread             :: proc(gen: ^LLVMBCGen, inst: ^IRInst, a: ^Uint64, b: ^Uint64) -> ^Type ---
	llvmbc_operand_def        :: proc(gen: ^LLVMBCGen, inst: ^IRInst, index: Length) -> ^IRInst ---
	llvmbc_operand_type       :: proc(gen: ^LLVMBCGen, inst: ^IRInst, index: Length) -> ^Type ---
	llvmbc_result_type        :: proc(gen: ^LLVMBCGen, inst: ^IRInst) -> ^Type ---
	llvmbc_extract_value      :: proc(gen: ^LLVMBCGen, type: Uint32, aggregate: Uint64, index: Uint64) -> Uint64 ---
	llvmbc_insert_value       :: proc(gen: ^LLVMBCGen, aggregate: Uint64, part: Uint64, index: Uint64) -> Uint64 ---
	llvmbc_ret                :: proc(gen: ^LLVMBCGen, value: Uint64) -> Uint64 ---
	llvmbc_ret_void           :: proc(gen: ^LLVMBCGen) -> Uint64 ---
	llvmbc_add                :: proc(gen: ^LLVMBCGen, ref: Uint64) ---
	llvmbc_mark               :: proc(gen: ^LLVMBCGen) -> Length ---
	llvmbc_string_            :: proc(gen: ^LLVMBCGen, text: String) -> Uint64 ---
	llvmbc_format_            :: proc(gen: ^LLVMBCGen, format: String, args: ^Any, count: Length) -> String ---
	llvmbc_node               :: proc(gen: ^LLVMBCGen, operands: ^Uint64, count: Length) -> Uint64 ---
	llvmbc_node_from          :: proc(gen: ^LLVMBCGen, mark: Length) -> Uint64 ---
	llvmbc_named_list         :: proc(gen: ^LLVMBCGen, name: String, mark: Length) ---
	llvmbc_named_from         :: proc(gen: ^LLVMBCGen, name: String, mark: Length) ---
	llvmbc_entry_node         :: proc(gen: ^LLVMBCGen) -> Uint64 ---
	llvmbc_write_module       :: proc(gen: ^LLVMBCGen, triple: String, layout: String) -> Uint64 ---
	llvmbc_math               :: proc(gen: ^LLVMBCGen) -> Uint32 ---
	llvmbc_int                :: proc(gen: ^LLVMBCGen, bits: Uint32) -> Uint32 ---
	llvmbc_scalar             :: proc(gen: ^LLVMBCGen, scalar: ScalarType) -> Uint32 ---
	llvmbc_overload           :: proc(text: ^Uint8, scalar: ScalarType, lanes: Uint32) -> String ---
	llvmbc_vector             :: proc(gen: ^LLVMBCGen, count: Uint32, elem: Uint32) -> Uint32 ---
	llvmbc_array              :: proc(gen: ^LLVMBCGen, count: Uint64, elem: Uint32) -> Uint32 ---
	llvmbc_pointer            :: proc(gen: ^LLVMBCGen, target: Uint32, space: Uint32) -> Uint32 ---
	llvmbc_named_struct       :: proc(gen: ^LLVMBCGen, name: String, fields: ^Uint32, count: Length) -> Uint32 ---
	llvmbc_opaque             :: proc(gen: ^LLVMBCGen, name: String) -> Uint32 ---
	llvmbc_struct             :: proc(gen: ^LLVMBCGen, fields: ^Uint32, count: Length, packed: Bool) -> Uint32 ---
	llvmbc_intrinsic          :: proc(gen: ^LLVMBCGen, name: String, result: Uint32, args: LLVMBCValues, attributes: Uint32) -> Uint64 ---
	llvmbc_constant_int       :: proc(gen: ^LLVMBCGen, bits: Uint32, value: Uint64) -> Uint64 ---
	llvmbc_constant_undef     :: proc(gen: ^LLVMBCGen, type: Uint32) -> Uint64 ---
	llvmbc_constant_null      :: proc(gen: ^LLVMBCGen, type: Uint32) -> Uint64 ---
	llvmbc_constant_number    :: proc(gen: ^LLVMBCGen, scalar: ScalarType, imm: Uint64) -> Uint64 ---
	llvmbc_constant_aggregate :: proc(gen: ^LLVMBCGen, type: Uint32, values: LLVMBCValues) -> Uint64 ---
	llvmbc_value_node         :: proc(gen: ^LLVMBCGen, type: Uint32, value: Uint64) -> Uint64 ---
	llvmbc_int_node           :: proc(gen: ^LLVMBCGen, bits: Uint32, value: Uint64) -> Uint64 ---
	llvmbc_extract_element    :: proc(gen: ^LLVMBCGen, type: Uint32, vector: Uint64, lane: Uint64) -> Uint64 ---
	llvmbc_extract_element_at :: proc(gen: ^LLVMBCGen, type: Uint32, vector: Uint64, index: Uint64) -> Uint64 ---
	llvmbc_build_vector       :: proc(gen: ^LLVMBCGen, type: Uint32, parts: LLVMBCValues) -> Uint64 ---
	llvmbc_op                 :: proc(gen: ^LLVMBCGen, opcode: IROpcode, a: Uint64, b: Uint64) -> Uint64 ---
	llvmbc_cast               :: proc(gen: ^LLVMBCGen, value: Uint64, type: Uint32, code: Uint32) -> Uint64 ---
	llvmbc_compare_null       :: proc(gen: ^LLVMBCGen, value: Uint64, opcode: IROpcode) -> Uint64 ---
	llvmbc_atomic             :: proc(gen: ^LLVMBCGen, operation: LLVMBCAtomic, pointer: Uint64, value: Uint64) -> Uint64 ---
	llvmbc_compare_exchange   :: proc(gen: ^LLVMBCGen, pointer: Uint64, compare: Uint64, value: Uint64) -> Uint64 ---
	llvmbc_alloca             :: proc(gen: ^LLVMBCGen, allocated: Uint32, align: Uint32) -> Uint64 ---
	llvmbc_local              :: proc(gen: ^LLVMBCGen, target: ^Type) -> Uint64 ---
	llvmbc_load               :: proc(gen: ^LLVMBCGen, pointer: Uint64, type: Uint32, align: Uint32) -> Uint64 ---
	llvmbc_store              :: proc(gen: ^LLVMBCGen, pointer: Uint64, value: Uint64, align: Uint32) -> Uint64 ---
	llvmbc_map_value          :: proc(gen: ^LLVMBCGen, value: IRValue, ref: Uint64) ---
	llvmbc_index_value        :: proc(gen: ^LLVMBCGen, inst: ^IRInst, index: Length, bits: Uint32) -> Uint64 ---
	llvmbc_scope              :: proc(gen: ^LLVMBCGen, inst: ^IRInst, at: Length) -> Uint32 ---
	llvmbc_uses_int           :: proc(gen: ^LLVMBCGen, bits: Uint32) -> Bool ---
	llvmbc_uses_float         :: proc(gen: ^LLVMBCGen, bits: Uint32) -> Bool ---
	llvmbc_uses_type          :: proc(gen: ^LLVMBCGen, type: Uint32) -> Bool ---
}

IREvalFlags :: Uint32

IREvalFlag :: enum i32 {
	// Treat results that targets are allowed to compute differently, like the zero from
	// min(-0.0, 0.0), as unsupported.
	SKD_IR_EVAL_PORTABLE = 1,
}

IREvalResult :: enum i32 {
	// Evaluated and written to 'out'.
	OK          = 0,

	// Not evaluated because an operand is unknown, the opcode is not implemented for these operands,
	// or the result differs by target under SKD_IR_EVAL_PORTABLE.
	UNSUPPORTED = 1,

	// Undefined behaviour for these operands, as in a division by zero or a clamp with the low bound
	// above the high bound. The defined result is written to 'out' and a description to 'reason'.
	UNDEFINED   = 2,
}

IREval :: struct {
	module:   ^IRModule,
	function: ^IRFunction,
	fast:     Uint32,
	flags:    IREvalFlags,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_evaluates         :: proc(opcode: Uint32) -> Bool ---
	ir_eval_canonicalize :: proc(eval: ^IREval, type: ^Type, lane: Uint64) -> Uint64 ---
	ir_eval_opcode       :: proc(eval: ^IREval, opcode: IROpcode, type: ^Type, operands: ^Const, count: Length, out: ^Uint64, reason: ^String) -> IREvalResult ---
	ir_eval              :: proc(eval: ^IREval, inst: ^IRInst, operands: ^Const, out: ^Uint64, view: ^Const, reason: ^String) -> IREvalResult ---
	ir_eval_operand      :: proc(module: ^IRModule, function: ^IRFunction, constants: ^Const, inst: ^IRInst, index: Length, storage: ^Uint64) -> Const ---
	ir_eval_value        :: proc(ctx: ^Context, eval: ^IREval, constants: ^Const, inst: ^IRInst, allocator: ^Allocator, reason: ^String) -> IREvalResult ---
	ir_eval_literal      :: proc(eval: ^IREval, type: ^Type, lane: Uint64) -> IROperand ---
	ir_eval_fold         :: proc(module: ^IRModule, function: ^IRFunction, inst: ^IRInst, folded: ^IROperand) -> Bool ---
	ir_image_write       :: proc(module: ^IRModule, stream: ^Stream, ctx: ^Context) -> Status ---
	ir_image_read        :: proc(module: ^IRModule, bytes: String, ctx: ^Context) -> Status ---
}

IRVerifier :: struct {
	ctx:      ^Context,
	module:   ^IRModule,
	function: ^IRFunction,
	owner:    String, // function or global being verified, for reports

	types: struct {
		table:  Table,  // done when checked, backed by a scratch arena of the context
		keys:   ^^Type, // done when checked, backed by a scratch arena of the context
		values: ^Bool,  // done when checked, backed by a scratch arena of the context
	}, // done when checked, backed by a scratch arena of the context

	nominals: struct {
		table: Table,   // backed by a scratch arena of the context
		keys:  ^String, // backed by a scratch arena of the context
	}, // backed by a scratch arena of the context

	imports: struct {
		table: Table,   // module names imported, backed by a scratch arena of the context
		keys:  ^String, // module names imported, backed by a scratch arena of the context
	}, // module names imported, backed by a scratch arena of the context

	allocator:    ^Allocator,
	defined:      Bitset,   // for the function being checked, backed by a scratch arena of the context
	ever_defined: Bitset,   // every value defined so far, backed by the same arena as defined
	owned:        Bitset,   // blocks some if or loop names, backed by the same arena as defined
	reached:      Bitset,   // blocks walked, backed by the same arena as defined
	constant:     Bitset,
	constructs:   Bitset,
	scope:        ^IRValue, // backed by a scratch arena of the context
	calls:        ^Uint32,
	starts:       ^Length,
	bindings:     ^Arg,     // backed by a scratch arena of the context

	scoped: struct {
		table: Table,  // backed by a scratch arena of the context
		keys:  ^^Type, // backed by a scratch arena of the context
	}, // backed by a scratch arena of the context

	slots:         Table,
	operands:      ^IROperandType, // operands of the instruction being checked, backed by a scratch arena of the context
	results:       ^^Type,         // backed by a scratch arena of the context
	generic:       Bool,
	has_const_ops: Bool,
	reads_unset:   Bool,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_verify        :: proc(module: ^IRModule, ctx: ^Context) -> Status ---
	ir_verifier_init :: proc(verifier: ^IRVerifier, module: ^IRModule, ctx: ^Context) ---
	ir_verifier_fini :: proc(verifier: ^IRVerifier) ---

	// Verify 'function', defined after the rest of the module was verified.
	ir_verify_function :: proc(verifier: ^IRVerifier, function: ^IRFunction) -> Status ---
}

IRCloneKey :: struct {
	buffer: ^Uint64,
	length: Length,
}

IRResolved :: struct {
	template_id: Uint32,
	instance:    ^Type,
}

IRInstancer :: struct {
	ctx:       ^Context,
	module:    ^IRModule,
	builder:   ^IRBuilder,
	evaluator: ^Eval,
	locate:    IRLocate,
	allocator: ^Allocator,

	clones: struct {
		table:  Table,       // made for a template and type, or a function and its argument roots
		keys:   ^IRCloneKey, // made for a template and type, or a function and its argument roots
		values: ^Uint32,     // made for a template and type, or a function and its argument roots
	}, // made for a template and type, or a function and its argument roots

	resolved_callees: struct {
		table:  Table,       // by the function type named
		keys:   ^^Type,      // by the function type named
		values: ^IRResolved, // by the function type named
	}, // by the function type named

	n_functions:         Length,
	n_templates:         Length,
	n_values:            Uint64,
	n_cloned_values:     Uint64,
	max_cloned_values:   Uint64,
	instantiation_depth: Length,
	built_values:        ^IROperand, // by template value, backed by a scratch arena of the context
	pending_phis:        ^^IRInst,   // backed by a scratch arena of the context

	substituted: struct {
		table:        Table,  // types of this instance, backed by a scratch arena of the context
		keys, values: ^^Type, // types of this instance, backed by a scratch arena of the context
	}, // types of this instance, backed by a scratch arena of the context

	runtime_steps:          ^IROperand, // of the call being cloned for, backed by a scratch arena of the context
	constants:              ^Const,     // by template value, backed by a scratch arena of the context
	phi_jumped_arms:        ^Uint8,     // by template value, backed by a scratch arena of the context
	iv_values:              ^Uint64,    // of the loop.consts being unrolled, backed by a scratch arena of the context
	key:                    ^Uint64,    // of the clone being looked up, backed by a scratch arena of the context
	pending_instantiations: ^Uint32,    // backed by a scratch arena of the context
	pending:                Bitset,
	callers_to_clone_for:   ^Uint32,    // backed by a scratch arena of the context
	dropped_args:           ^IRValue,
	value_uses:             ^Uint32,
	scratch:                ^Arena,
	stack:                  ^Stack,     // of the execute the instancer runs in
	unknown:                Bitset,     // by template value, set when it depends on a constant with no value yet, backed by SKDIRInstancer::scratch
	eval:                   IREval,
	verifier:               IRVerifier, // of instances of templates read from an image
	bindings:               ^Arg,
	latch_value:            Uint64,
	loop_unrolls:           Length,
	jumped_arms:            Uint8,
	unreachable:            Bool,
	loop_breaks:            Bool,
	latched:                Bool,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	ir_instancer_init        :: proc(instancer: ^IRInstancer, builder: ^IRBuilder, allocator: ^Allocator, evaluator: ^Eval) ---
	ir_instancer_fini        :: proc(instancer: ^IRInstancer) ---
	ir_instancer_instantiate :: proc(instancer: ^IRInstancer, stack: ^Stack) -> Bool ---
	ir_instancer_request     :: proc(instancer: ^IRInstancer, stack: ^Stack, template_id: Uint32, type: ^Type, at: Location, id: ^Uint32) -> Bool ---
}

LinkSource :: struct {
	module:    ^IRModule,
	prefix:    String,
	ids:       [4]^Uint32,
	file_ids:  ^Uint32,
	n_aliases: Length,
}

Linker :: struct {
	ctx:               ^Context,
	status:            Status,
	builder:           ^IRBuilder,
	output:            ^IRModule,
	allocator:         ^Allocator,
	types:             TypeCloner,
	different:         ^Type,
	sources:           ^LinkSource,
	sources_by_module: Table,
	globals:           Table,

	given: struct {
		table: Table,
		keys:  ^String,
	},

	undefined: Table,

	imports: struct {
		table: Table,
		keys:  ^String,
	},

	files: struct {
		table: Table,
		keys:  ^IRFile,
	},

	storage:   ^IRFile,
	instancer: IRInstancer,
}

LinkOptions :: struct {
	modules: IRModules,
	eval:    EvalOptions,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	link_default_options :: proc() -> LinkOptions ---
	linker_init          :: proc(linker: ^Linker, builder: ^IRBuilder, allocator: ^Allocator, evaluator: ^Eval) ---
	linker_fini          :: proc(linker: ^Linker) ---
	linker_add           :: proc(linker: ^Linker, module: ^IRModule) -> Status ---
	linker_instantiate   :: proc(linker: ^Linker) -> Status ---
	linker_instance      :: proc(linker: ^Linker, module: ^IRModule, generic: Uint32, type: ^Type, at: Location, id: ^Uint32) -> Status ---
	linker_function      :: proc(linker: ^Linker, module: ^IRModule, function: Uint32, id: ^Uint32) -> Bool ---

	// Link 'options->modules' into an uninitialized 'output'. 'output' is initialized whether or not
	// linking succeeds and must be finalized with skd_ir_module_fini.
	link :: proc(options: ^LinkOptions, output: ^IRModule, ctx: ^Context) -> Status ---
}

F16_MANTISSA :: 10
F16_EXPONENT :: 5
F16_SIGN     :: (F16_MANTISSA+F16_EXPONENT)
F16_UEXP_MAX :: ((1<<F16_EXPONENT)-1)
F16_BIAS     :: (F16_UEXP_MAX>>1)
F16_IEXP_MIN :: (1-F16_BIAS)
F16_IEXP_MAX :: F16_BIAS
F32_MANTISSA :: 23
F32_EXPONENT :: 8
F32_SIGN     :: (F32_MANTISSA+F32_EXPONENT)
F32_UEXP_MAX :: ((1<<F32_EXPONENT)-1)
F32_BIAS     :: (F32_UEXP_MAX>>1)
F32_IEXP_MIN :: (1-F32_BIAS)
F32_IEXP_MAX :: F32_BIAS
F64_MANTISSA :: 52
F64_EXPONENT :: 11
F64_SIGN     :: (F64_MANTISSA+F64_EXPONENT)
F64_UEXP_MAX :: ((1<<F64_EXPONENT)-1)
F64_BIAS     :: (F64_UEXP_MAX>>1)
F64_IEXP_MIN :: (1-F64_BIAS)
F64_IEXP_MAX :: F64_BIAS
ILOGB_NONE   :: (-0x7fffffff-1)
ILOGB_INF    :: 0x7fffffff

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	f16_trunc       :: proc(x: Float16) -> Float16 ---
	f16_floor       :: proc(x: Float16) -> Float16 ---
	f16_ceil        :: proc(x: Float16) -> Float16 ---
	f16_round       :: proc(x: Float16) -> Float16 ---
	f16_rint        :: proc(x: Float16) -> Float16 ---
	f16_frexp       :: proc(x: Float16, exponent: ^Sint32) -> Float16 ---
	f16_fmod        :: proc(x: Float16, y: Float16) -> Float16 ---
	f16_scalbn      :: proc(x: Float16, n: Sint32) -> Float16 ---
	f16_ilogb       :: proc(x: Float16) -> Sint32 ---
	f16_significand :: proc(x: Float16) -> Float16 ---
	f16_modf        :: proc(x: Float16, whole: ^Float16) -> Float16 ---
	f32_trunc       :: proc(x: Float32) -> Float32 ---
	f32_floor       :: proc(x: Float32) -> Float32 ---
	f32_ceil        :: proc(x: Float32) -> Float32 ---
	f32_round       :: proc(x: Float32) -> Float32 ---
	f32_rint        :: proc(x: Float32) -> Float32 ---
	f32_frexp       :: proc(x: Float32, exponent: ^Sint32) -> Float32 ---
	f32_fmod        :: proc(x: Float32, y: Float32) -> Float32 ---
	f32_scalbn      :: proc(x: Float32, n: Sint32) -> Float32 ---
	f32_ilogb       :: proc(x: Float32) -> Sint32 ---
	f32_significand :: proc(x: Float32) -> Float32 ---
	f32_modf        :: proc(x: Float32, whole: ^Float32) -> Float32 ---
	f64_trunc       :: proc(x: Float64) -> Float64 ---
	f64_floor       :: proc(x: Float64) -> Float64 ---
	f64_ceil        :: proc(x: Float64) -> Float64 ---
	f64_round       :: proc(x: Float64) -> Float64 ---
	f64_rint        :: proc(x: Float64) -> Float64 ---
	f64_frexp       :: proc(x: Float64, exponent: ^Sint32) -> Float64 ---
	f64_fmod        :: proc(x: Float64, y: Float64) -> Float64 ---
	f64_scalbn      :: proc(x: Float64, n: Sint32) -> Float64 ---
	f64_ilogb       :: proc(x: Float64) -> Sint32 ---
	f64_significand :: proc(x: Float64) -> Float64 ---
	f64_modf        :: proc(x: Float64, whole: ^Float64) -> Float64 ---
	f16_add         :: proc(a: Float16, b: Float16) -> Float16 ---
	f16_sub         :: proc(a: Float16, b: Float16) -> Float16 ---
	f16_mul         :: proc(a: Float16, b: Float16) -> Float16 ---
	f16_div         :: proc(a: Float16, b: Float16) -> Float16 ---
	f32_from_f16    :: proc(bits: Uint16) -> Float32 ---
	f16_from_f32    :: proc(x: Float32) -> Uint16 ---
	f16_from_f64    :: proc(value: Float64) -> Uint16 ---
	f64_sqrt        :: proc(x: Float64) -> Float64 ---
	f16_fma         :: proc(a: Float16, b: Float16, _c: Float16) -> Float16 ---
	f32_sqrt        :: proc(x: Float32) -> Float32 ---
	f32_rsqrt       :: proc(x: Float32) -> Float32 ---
	f32_fma         :: proc(x: Float32, y: Float32, z: Float32) -> Float32 ---
	f32_sin         :: proc(x: Float32) -> Float32 ---
	f32_cos         :: proc(x: Float32) -> Float32 ---
	f32_tan         :: proc(x: Float32) -> Float32 ---
	f32_asin        :: proc(x: Float32) -> Float32 ---
	f32_acos        :: proc(x: Float32) -> Float32 ---
	f32_atan        :: proc(x: Float32) -> Float32 ---
	f32_atan2       :: proc(y: Float32, x: Float32) -> Float32 ---
	f32_sinh        :: proc(x: Float32) -> Float32 ---
	f32_cosh        :: proc(x: Float32) -> Float32 ---
	f32_tanh        :: proc(x: Float32) -> Float32 ---
	f32_asinh       :: proc(x: Float32) -> Float32 ---
	f32_acosh       :: proc(x: Float32) -> Float32 ---
	f32_atanh       :: proc(x: Float32) -> Float32 ---
	f32_sinpi       :: proc(x: Float32) -> Float32 ---
	f32_cospi       :: proc(x: Float32) -> Float32 ---
	f32_tanpi       :: proc(x: Float32) -> Float32 ---
	f32_exp         :: proc(x: Float32) -> Float32 ---
	f32_exp2        :: proc(x: Float32) -> Float32 ---
	f32_exp10       :: proc(x: Float32) -> Float32 ---
	f32_log         :: proc(x: Float32) -> Float32 ---
	f32_log2        :: proc(x: Float32) -> Float32 ---
	f32_log10       :: proc(x: Float32) -> Float32 ---
	f32_pow         :: proc(x: Float32, y: Float32) -> Float32 ---
	opt_dce         :: proc(module: ^IRModule, removed: ^Length, ctx: ^Context) ---
	opt_globaldce   :: proc(module: ^IRModule, removed: ^Length, ctx: ^Context) ---
	opt_cse         :: proc(module: ^IRModule, replaced: ^Length, ctx: ^Context) ---
	opt_fold        :: proc(module: ^IRModule, changed: ^Length, ctx: ^Context) ---
	opt_algebra     :: proc(module: ^IRModule, changed: ^Length, ctx: ^Context) ---
	opt_bits        :: proc(module: ^IRModule, changed: ^Length, ctx: ^Context) ---

	// Memory walk for IR modules that does dead store elimination, redundant load elimination, and load
	// narrowing as selected by the flags.
	opt_mem :: proc(module: ^IRModule, flags: OptFlags, stats: ^OptStats, ctx: ^Context) ---

	// Promotion of locals into SSA values. Only locals that are loaded and stored whole are promoted.
	// PHIs are inserted after every if and at both the top and the exit of every loop.
	opt_mem2reg :: proc(module: ^IRModule, promoted: ^Length, ctx: ^Context) ---

	// Scalar replacement of aggregates in values. Structs and arrays built and read in pieces become
	// one value per leaf. Extracts at a constant index read the leaf directly.
	opt_sroa :: proc(module: ^IRModule, split: ^Length, ctx: ^Context) ---

	// Inliner for IR modules. Every call to a function with a body is replaced by a clone of that body.
	// Callees are inlined before their callers.
	opt_inline        :: proc(module: ^IRModule, inlined: ^Length, ctx: ^Context) ---
	opt_inline_always :: proc(module: ^IRModule, inlined: ^Length, ctx: ^Context) ---

	// If-conversion for IR modules. Ifs whose arms only compute a few values are replaced by both arms
	// and selects between the results. Inner ifs are converted before outer ones.
	opt_ifconv :: proc(module: ^IRModule, converted: ^Length, ctx: ^Context) ---
	opt_invert :: proc(module: ^IRModule, inverted: ^Length, ctx: ^Context) ---
}

BTOTokenKind :: enum i32 {
	EOF        = 0,
	IDENT      = 1,
	LIT_INT    = 2,
	LIT_FLOAT  = 3,
	LIT_STRING = 4,
	ERROR      = 5,
	FN         = 6,
	IF         = 7,
	ELSE       = 8,
	FOR        = 9,
	RETURN     = 10,
	BREAK      = 11,
	CONTINUE   = 12,
	KILL       = 13,
	DEMOTE     = 14,
	ENUM       = 15,
	DOMAIN     = 16,
	STRUCT     = 17,
	FEATURE    = 18,
	INTERFACE  = 19,
	TYPE       = 20,
	LET        = 21,
	CONST      = 22,
	IMPORT     = 23,
	EXPORT     = 24,
	MODULE     = 25,
	USING      = 26,
	WITH       = 27,
	REQUIRES   = 28,
	IN         = 29,
	SELF       = 30,
	THREAD     = 31,
	SIMDGROUP  = 32,
	WORKGROUP  = 33,
	STORAGE    = 34,
	CONSTANT   = 35,
	TRUE       = 36,
	FALSE      = 37,
	ANY        = 38,
	ALL        = 39,
	LPAREN     = 40,
	RPAREN     = 41,
	LBRACKET   = 42,
	RBRACKET   = 43,
	LBRACE     = 44,
	RBRACE     = 45,
	COMMA      = 46,
	SEMI       = 47,
	COLON      = 48,
	DEFINE     = 49,
	DOT        = 50,
	DDOT       = 51,
	IRANGE     = 52,
	XRANGE     = 53,
	ELLIPSIS   = 54,
	DOLLAR     = 55,
	QUESTION   = 56,
	ARROW      = 57,
	ASSIGN     = 58,
	EQ         = 59,
	LNOT       = 60,
	NE         = 61,
	LT         = 62,
	LEQ        = 63,
	LSHIFT     = 64,
	CLSHIFT    = 65,
	GT         = 66,
	GEQ        = 67,
	RSHIFT     = 68,
	CRSHIFT    = 69,
	ADD        = 70,
	CADD       = 71,
	SUB        = 72,
	CSUB       = 73,
	MUL        = 74,
	CMUL       = 75,
	POW        = 76,
	CPOW       = 77,
	DIV        = 78,
	CDIV       = 79,
	MOD        = 80,
	CMOD       = 81,
	BAND       = 82,
	CBAND      = 83,
	LAND       = 84,
	CLAND      = 85,
	BOR        = 86,
	CBOR       = 87,
	LOR        = 88,
	CLOR       = 89,
	BXOR       = 90,
	CBXOR      = 91,
	AT         = 92,
	CAT        = 93,
	BNOT       = 94,
	COUNT      = 95,
}

BTOTokenFlag :: enum i32 {
	SYMBOLIC = 1,
	OPENS    = 2,
	CLOSES   = 4,
	ENDS     = 8,
	STARTS   = 16,
	SPACE    = 32,
	COMPOUND = 64,
	COMPARE  = 128,
	LOGICAL  = 256,
	BITWISE  = 512,
}

BTOTokenRow :: struct {
	text:       String,
	op:         Operator,
	flags:      Uint16,
	precedence: Uint8,
}

BTOToken :: struct {
	kind:     BTOTokenKind,
	location: Location,
	text:     String,

	as: struct #raw_union {
		doc:   String,
		error: String,
	},
}

BTOLexer :: struct {
	source:   String,
	position: Length,
	previous: BTOTokenKind,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_token_row")
	bto_token_row          :: proc(kind: BTOTokenKind) -> ^BTOTokenRow ---
	@(link_name="bto_lex_init")
	bto_lex_init           :: proc(lexer: ^BTOLexer, source: String) ---
	@(link_name="bto_lex_tokens")
	bto_lex_tokens         :: proc(lexer: ^BTOLexer, tokens: ^BTOToken, count: Length) -> Length ---
	@(link_name="bto_lex_split_doc_line")
	bto_lex_split_doc_line :: proc(doc: ^String, line: ^String) -> Bool ---
}

BTOASTNodes :: struct {
	buffer: ^^BTOASTNode,
	length: Length,
}

BTOASTKind :: enum i32 {
	ROOT          = 0,
	POISON_TYPE   = 1,
	POISON_EXPR   = 2,
	POISON_STMT   = 3,
	POISON_DECL   = 4,
	MODULE        = 5,
	IMPORT        = 6,
	USING         = 7,
	USING_MODULE  = 8,
	FN            = 9,
	PARAM         = 10,
	PARAMS        = 11,
	WITH          = 12,
	WITH_PARAM    = 13,
	GENERICS      = 14,
	REQUIRES      = 15,
	GENERIC       = 16,
	STRUCT        = 17,
	FIELD         = 18,
	FIELDS        = 19,
	ENUM          = 20,
	ENUMERATOR    = 21,
	DOMAIN        = 22,
	ALIAS         = 23,
	DECL          = 24,
	LET           = 25,
	PATTERN       = 26,
	BIT_FIELD     = 27,
	CONST         = 28,
	ATTR          = 29,
	ATTRS         = 30,
	BLOCK         = 31,
	IF            = 32,
	FOR           = 33,
	CONST_IF      = 34,
	CONST_FOR     = 35,
	RETURN        = 36,
	BREAK         = 37,
	CONTINUE      = 38,
	KILL          = 39,
	DEMOTE        = 40,
	ASSIGN        = 41,
	EXPR_STMT     = 42,
	IDENT         = 43,
	LITERAL       = 44,
	SELECTOR      = 45,
	UNARY         = 46,
	REF           = 47,
	DEREF         = 48,
	BINARY        = 49,
	RANGE         = 50,
	CONDITIONAL   = 51,
	CAST          = 52,
	SPREAD        = 53,
	KEY_VALUE     = 54,
	CALL          = 55,
	INSTANCE      = 56,
	PLACEHOLDER   = 57,
	INDEX         = 58,
	FIELD_EXPR    = 59,
	COMPOUND      = 60,
	PACK          = 61,
	TYPE_NAME     = 62,
	TYPE_BRACKET  = 63,
	TYPE_TUPLE    = 64,
	TYPE_REF      = 65,
	TYPE_FUNCTION = 66,
	TYPE_SPACE    = 67,
}

// Attributes by ID: the rows of tab/attribute.inl, then the builtins of SKDIRBuiltin from
// BTO_ATTR_BUILTINS. Names that are neither are BTO_ATTR_UNKNOWN.
BTOAttr :: enum i32 {
	STAGE            = 0,
	WORKGROUP_SIZE   = 1,
	WORKGROUP_LIMIT  = 2,
	EARLY_DEPTH_TEST = 3,
	EXPORT           = 4,
	OPCODE           = 5,
	INTRINSIC        = 6,
	CONST            = 7,
	OPERAND          = 8,
	LAYOUT           = 9,
	INTERPOLATE      = 10,
	INVARIANT        = 11,
	FORMAT           = 12,
	MATH             = 13,
	INLINE           = 14,
	HEAP             = 15,
	ATTRIBUTE        = 16,
	CONTEXT          = 17,
	LOCATION         = 18,
	COLOR            = 19,
	STORAGE          = 20,
	CONSTANT         = 21,
	IMMEDIATE        = 22,
	IMAGE            = 23,
	TEXTURE          = 24,
	SAMPLER          = 25,
	BUILTINS         = 26,
	UNKNOWN          = 63,
}

BTOBracket :: enum i32 {
	ARRAY   = 0,
	TABLE   = 1,
	LAYER   = 2,
	VECTOR  = 3,
	MATRIX  = 4,
	IMAGE   = 5,
	SAMPLED = 6,
	TEXTURE = 7,
}

BTOChannels :: enum i32 {
	NONE      = 0,
	R         = 1,
	RG        = 2,
	RGBA      = 3,
	R11G11B10 = 4,
	RGB10A2   = 5,
	COUNT     = 6,
}

BTOEncoding :: enum i32 {
	F32     = 0,
	F16     = 1,
	I32     = 2,
	I16     = 3,
	I8      = 4,
	U32     = 5,
	U16     = 6,
	U8      = 7,
	UNORM16 = 8,
	UNORM8  = 9,
	SNORM16 = 10,
	SNORM8  = 11,
	COUNT   = 12,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_ast_image_format")
	bto_ast_image_format :: proc(channels: BTOChannels, encoding: BTOEncoding, texel: ScalarKind) -> IRFormat ---
}

BTOASTClass :: enum i32 {
	NODE    = 0,
	LITERAL = 1,
	STMT    = 2,
	EXPR    = 3,
	REF     = 4,
	DECL    = 5,
}

BTOASTNode :: struct {
	kind:      Uint8,
	op:        Uint8,
	constancy: Uint8, // bits of BTOSemaConst, set by sema
	count:     Uint32,
	location:  [2]Location,
	resolved:  ^Type,
	constant:  ^Const,
}

BTOASTLiteral :: struct {
	node:      BTOASTNode,
	text:      String,
	integer:   Uint64,
	truncated: Uint64, // magnitude of a float literal truncated toward zero
	single:    Uint32, // f32 bits of a number literal
	half:      Uint32, // f32 bits of a number literal rounded to f16
	fits:      Bool,
}

BTOASTStmt :: struct {
	node:   BTOASTNode,
	attrs:  ^BTOASTNode,
	target: ^BTOASTNode,
}

BTOASTExpr :: struct {
	node:   BTOASTNode,
	target: ^BTOASTNode,
	type:   ^BTOASTNode,
}

BTOASTRef :: struct {
	expr:  BTOASTExpr,
	name:  String,
	index: Uint32, // position of a field or enumerator, or scope with stages above it for a function, set by sema, the BTOAttr of an attribute, or the SKDSpace of a space plus 1
	at:    Location,
}

BTOASTDecl :: struct {
	ref:        BTOASTRef,
	attrs:      ^BTOASTNode,
	doc:        String,
	attributes: Uint64, // bit per BTOAttr of the attributes, set by bto_ast_mark_attrs
	stage:      Uint8,  // SKDIRStage of an entry point, SKD_IR_STAGE_COUNT for a bad stage
	bind:       Uint8,  // SKDIRBind of a field's first binding attribute
	binding:    Uint8,  // BTOAttr of a field's first binding attribute
	second:     Uint32, // position of a field's second binding attribute plus 1, or 0
}

BTOASTPart :: struct {
	item:   ^BTOASTNode,
	type:   ^Type,
	child:  Length,
	part:   Length,
	slot:   Length,
	offset: Length,
}

BTOASTSubject :: enum i32 {
	FN     = 1,
	ENTRY  = 2,
	TYPE   = 4,
	CONST  = 8,
	FIELD  = 16,
	BLOCK  = 32,
	STRUCT = 64,
}

BTOASTKindRow :: struct {
	text:     String,
	cls:      Uint8,
	subjects: Uint8,
	items:    Uint8,
}

BTOAST :: struct {
	arena:    Arena,       // backed by the context's system allocator
	types:    TypeTable,   // backed by BTOAST::arena
	name:     String,      // file name
	path:     String,      // resolved file path
	module:   String,      // module name from 'module foo;', or empty
	source:   String,
	lines:    Lines,       // backed by BTOAST::arena
	hash:     Digest,
	root:     ^BTOASTNode,
	imported: BTOASTNodes, // nodes made by sema for exports of the imports
	imports:  IRNames,     // imported module names, backed by BTOAST::arena

	provided: struct {
		table:  Table,         // with-providers per call, backed by BTOAST::arena
		keys:   ^^BTOASTNode,  // with-providers per call, backed by BTOAST::arena
		values: ^^^BTOASTNode, // with-providers per call, backed by BTOAST::arena
	}, // with-providers per call, backed by BTOAST::arena

	failed: Bool,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_ast_mark_attrs")
	bto_ast_mark_attrs       :: proc(node: ^BTOASTNode) ---
	@(link_name="bto_ast_literal_value")
	bto_ast_literal_value    :: proc(node: ^BTOASTNode, type: ^Type, negate: Bool) -> Uint64 ---
	@(link_name="bto_ast_attr")
	bto_ast_attr             :: proc(node: ^BTOASTNode, id: BTOAttr) -> ^BTOASTNode ---
	@(link_name="bto_ast_count_items")
	bto_ast_count_items      :: proc(list: ^BTOASTNode, first: Length) -> Length ---
	@(link_name="bto_ast_part_first")
	bto_ast_part_first       :: proc(list: ^BTOASTNode, first: Length) -> BTOASTPart ---
	@(link_name="bto_ast_arg_first")
	bto_ast_arg_first        :: proc(call: ^BTOASTNode) -> BTOASTPart ---
	@(link_name="bto_ast_part_next")
	bto_ast_part_next        :: proc(list: ^BTOASTNode, part: ^BTOASTPart) ---
	@(link_name="bto_ast_find_part")
	bto_ast_find_part        :: proc(list: ^BTOASTNode, first: Length, slot: Length) -> BTOASTPart ---
	@(link_name="bto_ast_find_arg")
	bto_ast_find_arg         :: proc(call: ^BTOASTNode, slot: Length) -> BTOASTPart ---
	@(link_name="bto_ast_find_arg_value")
	bto_ast_find_arg_value   :: proc(list: ^BTOASTNode, first: Length, slot: Length, from: ^^BTOASTNode, value: ^Uint64) -> Bool ---
	@(link_name="bto_ast_math")
	bto_ast_math             :: proc(node: ^BTOASTNode, otherwise: Uint8) -> Uint8 ---
	@(link_name="bto_ast_body")
	bto_ast_body             :: proc(fn: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_with")
	bto_ast_with             :: proc(fn: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_requires")
	bto_ast_requires         :: proc(fn: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_params")
	bto_ast_params           :: proc(structure: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_generics")
	bto_ast_generics         :: proc(fn: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_param_count")
	bto_ast_param_count      :: proc(fn: ^BTOASTNode) -> Length ---
	@(link_name="bto_ast_struct_of")
	bto_ast_struct_of        :: proc(type: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_is_type")
	bto_ast_is_type          :: proc(node: ^BTOASTNode) -> Bool ---
	@(link_name="bto_ast_chosen")
	bto_ast_chosen           :: proc(node: ^BTOASTNode) -> ^BTOASTNode ---
	@(link_name="bto_ast_has_const_params")
	bto_ast_has_const_params :: proc(fn: ^BTOASTNode) -> Bool ---
	@(link_name="bto_ast_scope")
	bto_ast_scope            :: proc(node: ^BTOASTNode) -> Uint8 ---
	@(link_name="bto_ast_endless")
	bto_ast_endless          :: proc(loop: ^BTOASTNode) -> Bool ---
	@(link_name="bto_ast_declared")
	bto_ast_declared         :: proc(node: ^BTOASTNode, space: Space) -> Bool ---
	@(link_name="bto_ast_init")
	bto_ast_init             :: proc(ast: ^BTOAST, ctx: ^Context) ---
	@(link_name="bto_ast_new")
	bto_ast_new              :: proc(ctx: ^Context, ast: ^BTOAST, kind: BTOASTKind, loc: Location, children: ^^BTOASTNode, count: Length, spare: Length, result: ^^BTOASTNode) -> Bool ---
	@(link_name="bto_ast_provide")
	bto_ast_provide          :: proc(ast: ^BTOAST, ctx: ^Context, call: ^BTOASTNode, providers: ^^BTOASTNode, count: Length) ---
	@(link_name="bto_ast_providers")
	bto_ast_providers        :: proc(ast: ^BTOAST, call: ^BTOASTNode) -> ^^BTOASTNode ---
	@(link_name="bto_ast_fini")
	bto_ast_fini             :: proc(ast: ^BTOAST) ---

	// Syntax-only parse into an uninitialized 'ast' without running semantic analysis.
	@(link_name="bto_parse_syntax")
	bto_parse_syntax   :: proc(name: String, source: String, ast: ^BTOAST, ctx: ^Context) -> Status ---
	@(link_name="bto_ast_print")
	bto_ast_print      :: proc(stream: ^Stream, ast: ^BTOAST) ---
	@(link_name="bto_ast_diagnostic")
	bto_ast_diagnostic :: proc(ast: ^BTOAST, status: Status, loc: Location) -> Diagnostic ---
	@(link_name="bto_ast_locate")
	bto_ast_locate     :: proc(udata: rawptr, at: Location) -> Diagnostic ---
	@(link_name="bto_ast_attach")
	bto_ast_attach     :: proc(ast: ^BTOAST, status: Status, loc: Location, kind: DiagnosticKind) -> Diagnostic ---
	@(link_name="bto_parse_is")
	bto_parse_is       :: proc(kind: BTOTokenKind, flag: BTOTokenFlag) -> Bool ---
	@(link_name="bto_ast_find")
	bto_ast_find       :: proc(node: ^BTOASTNode, offset: Location) -> ^BTOASTNode ---
}

BTO_AFFINE_TERMS :: 4
BTO_AFFINE_HUGE  :: 0x3fffffffffffffff
BTO_AFFINE_NONE  :: 0xffffffff

BTOAffineSlot :: enum i32 {
	LANES     = 0,
	LENGTH    = 1,
	LAYERS    = 2,
	SAMPLES   = 3,
	UNCOUNTED = 4,
}

BTOAffineResult :: enum i32 {
	ALWAYS    = 0,
	SOMETIMES = 1,
	NEVER     = 2,
}

BTOAffineSpan :: struct {
	low:  Sint64,
	high: Sint64,
}

BTOAffineSet :: struct {
	inexact: Bool,

	spans: struct {
		buffer: [16]BTOAffineSpan,
		length: Length,
	},
}

BTOAffineSlotRow :: struct {
	kinds:    Uint32,
	brackets: Uint32,
	arg:      Length,
	counts:   BTOAffineSet,
	message:  String,
}

BTOAffineTerm :: struct {
	unknown: Uint32,
	scale:   Sint64,
}

BTOAffine :: struct {
	bits: Uint32,
	sign: Bool,
	low:  Sint64,
	high: Sint64,

	terms: struct {
		buffer: [4]BTOAffineTerm,
		length: Length,
	},
}

BTOAffineUnknown :: struct {
	name:    String,
	set:     BTOAffineSet,
	least:   BTOAffine,
	most:    BTOAffine,
	bounded: Bool,
}

BTOAffineSpace :: struct {
	ctx:      ^Context,
	unknowns: ^BTOAffineUnknown,
}

BTOAffineProof :: struct {
	result:  BTOAffineResult,
	unknown: Uint32,
	witness: Sint64,
	want:    BTOAffineSet,
	have:    BTOAffineSet,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_affine_value")
	bto_affine_value        :: proc(type: ^Type, value: Uint64) -> Sint64 ---
	@(link_name="bto_affine_mul_sat")
	bto_affine_mul_sat      :: proc(a: Sint64, b: Sint64) -> Sint64 ---
	@(link_name="bto_affine_set")
	bto_affine_set          :: proc(low: Sint64, high: Sint64) -> BTOAffineSet ---
	@(link_name="bto_affine_type_set")
	bto_affine_type_set     :: proc(type: ^Type) -> BTOAffineSet ---
	@(link_name="bto_affine_least")
	bto_affine_least        :: proc(set: ^BTOAffineSet) -> Sint64 ---
	@(link_name="bto_affine_most")
	bto_affine_most         :: proc(set: ^BTOAffineSet) -> Sint64 ---
	@(link_name="bto_affine_add_span")
	bto_affine_add_span     :: proc(set: ^BTOAffineSet, low: Sint64, high: Sint64) ---
	@(link_name="bto_affine_intersect")
	bto_affine_intersect    :: proc(a: ^BTOAffineSet, b: ^BTOAffineSet) -> BTOAffineSet ---
	@(link_name="bto_affine_union")
	bto_affine_union        :: proc(a: ^BTOAffineSet, b: ^BTOAffineSet) -> BTOAffineSet ---
	@(link_name="bto_affine_within")
	bto_affine_within       :: proc(inner: ^BTOAffineSet, outer: ^BTOAffineSet) -> Bool ---
	@(link_name="bto_affine_print")
	bto_affine_print        :: proc(stream: ^Stream, set: ^BTOAffineSet, top: Sint64) ---
	@(link_name="bto_affine_relation")
	bto_affine_relation     :: proc(op: Operator, negate: Bool) -> BTOAffineSet ---
	@(link_name="bto_affine_bracket_slot")
	bto_affine_bracket_slot :: proc(bracket: BTOBracket) -> BTOAffineSlot ---
	@(link_name="bto_affine_values")
	bto_affine_values       :: proc(param: ^Type) -> BTOAffineSet ---
	@(link_name="bto_affine_range")
	bto_affine_range        :: proc(ctx: ^Context, owner: ^Type, index: Uint32) -> BTOAffineSet ---
	@(link_name="bto_affine_ranges_of")
	bto_affine_ranges_of    :: proc(ctx: ^Context, owner: ^Type, sets: ^BTOAffineSet) ---
	@(link_name="bto_affine_exact")
	bto_affine_exact        :: proc(value: Sint64) -> BTOAffine ---
	@(link_name="bto_affine_interval")
	bto_affine_interval     :: proc(low: Sint64, high: Sint64) -> BTOAffine ---
	@(link_name="bto_affine_unknown")
	bto_affine_unknown      :: proc(unknown: Uint32) -> BTOAffine ---
	@(link_name="bto_affine_is_exact")
	bto_affine_is_exact     :: proc(form: ^BTOAffine) -> Bool ---
	@(link_name="bto_affine_add")
	bto_affine_add          :: proc(space: ^BTOAffineSpace, a: ^BTOAffine, b: ^BTOAffine) -> BTOAffine ---
	@(link_name="bto_affine_scale")
	bto_affine_scale        :: proc(form: ^BTOAffine, scale: Sint64) -> BTOAffine ---
	@(link_name="bto_affine_sub")
	bto_affine_sub          :: proc(space: ^BTOAffineSpace, a: ^BTOAffine, b: ^BTOAffine) -> BTOAffine ---
	@(link_name="bto_affine_hull")
	bto_affine_hull         :: proc(space: ^BTOAffineSpace, form: ^BTOAffine) -> BTOAffineSpan ---
	@(link_name="bto_affine_fit")
	bto_affine_fit          :: proc(form: ^BTOAffine, type: ^Type) -> BTOAffine ---
	@(link_name="bto_affine_normalize")
	bto_affine_normalize    :: proc(space: ^BTOAffineSpace, form: ^BTOAffine) -> BTOAffine ---

	// Make the form of 'a op b'. Sums and scales by a constant are exact and other arithmetic is
	// widened to an interval. A comparison or logical operator is 0 or 1 when decided and the interval
	// [0, 1] otherwise.
	@(link_name="bto_affine_apply")
	bto_affine_apply         :: proc(space: ^BTOAffineSpace, op: Operator, a: ^BTOAffine, b: ^BTOAffine) -> BTOAffine ---
	@(link_name="bto_affine_type_interval")
	bto_affine_type_interval :: proc(type: ^Type) -> BTOAffine ---
	@(link_name="bto_affine_space_init")
	bto_affine_space_init    :: proc(space: ^BTOAffineSpace, ctx: ^Context) ---
	@(link_name="bto_affine_space_fini")
	bto_affine_space_fini    :: proc(space: ^BTOAffineSpace) ---
	@(link_name="bto_affine_push")
	bto_affine_push          :: proc(space: ^BTOAffineSpace, name: String, set: ^BTOAffineSet) -> Uint32 ---
	@(link_name="bto_affine_bound")
	bto_affine_bound         :: proc(space: ^BTOAffineSpace, unknown: Uint32, least: ^BTOAffine, most: ^BTOAffine) ---
	@(link_name="bto_affine_prove")
	bto_affine_prove         :: proc(space: ^BTOAffineSpace, form: ^BTOAffine, allowed: ^BTOAffineSet, proof: ^BTOAffineProof) ---
	@(link_name="bto_affine_solve")
	bto_affine_solve         :: proc(form: ^BTOAffine, allowed: ^BTOAffineSet) -> BTOAffineSet ---
	@(link_name="bto_affine_explain")
	bto_affine_explain       :: proc(stream: ^Stream, space: ^BTOAffineSpace, proof: ^BTOAffineProof) ---
}

BTOBuild :: struct {}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_build_new")
	bto_build_new           :: proc(ast: ^BTOAST, module: ^IRModule, ctx: ^Context) -> ^BTOBuild ---
	@(link_name="bto_build_delete")
	bto_build_delete        :: proc(build: ^BTOBuild) ---
	@(link_name="bto_build_part")
	bto_build_part          :: proc(build: ^BTOBuild, fns: BTOASTNodes) -> Status ---
	@(link_name="bto_build_find_function")
	bto_build_find_function :: proc(build: ^BTOBuild, fn: ^BTOASTNode, id: ^Uint32) -> Bool ---
	@(link_name="bto_build_instance_of")
	bto_build_instance_of   :: proc(build: ^BTOBuild, call: ^BTOASTNode) -> ^Type ---
	@(link_name="bto_build_rest")
	bto_build_rest          :: proc(build: ^BTOBuild) -> Status ---
}

BTOSemaOptions :: struct {
	ast:     ^BTOAST,
	eval:    EvalOptions,
	imports: IRModules,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_sema_default_options")
	bto_sema_default_options :: proc() -> BTOSemaOptions ---
	@(link_name="bto_sema")
	bto_sema                 :: proc(options: ^BTOSemaOptions, ctx: ^Context) -> Status ---
}

// Callback invoked by bto_parse to load each module imported by the source and transitively by
// those modules. Returns SKD_STATUS_OK and stores the loaded module in '*module' on success.
BTOImportFn :: proc "c" (udata: rawptr, name: String, at: Diagnostic, module: ^^IRModule) -> Status

BTOImport :: struct {
	fn:    BTOImportFn,
	udata: rawptr,
}

BTOParseOptions :: struct {
	name:    String,      // source file name for diagnostics
	source:  String,      // Bento source text
	eval:    EvalOptions, // limits for const fn evaluation during type checking
	imports: IRModules,   // modules already loaded and available to 'import'
	_import: BTOImport,   // optional callback to load imported modules on demand
}

BTOCompileOptions :: struct {
	ast:  ^BTOAST,     // parsed and type-checked AST from bto_parse
	eval: EvalOptions, // limits for instantiation-time evaluation
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_parse_default_options")
	bto_parse_default_options   :: proc() -> BTOParseOptions ---
	@(link_name="bto_compile_default_options")
	bto_compile_default_options :: proc() -> BTOCompileOptions ---

	// Parse and type-check 'options->source' into an uninitialized 'ast'. 'ast' is initialized whether
	// or not parsing succeeds and must be finalized with bto_ast_fini.
	@(link_name="bto_parse")
	bto_parse :: proc(options: ^BTOParseOptions, ast: ^BTOAST, ctx: ^Context) -> Status ---

	// Compile the type-checked 'options->ast' into an uninitialized 'module'. 'module' is initialized
	// whether or not compilation succeeds and must be finalized with skd_ir_module_fini.
	@(link_name="bto_compile")
	bto_compile :: proc(options: ^BTOCompileOptions, module: ^IRModule, ctx: ^Context) -> Status ---
}

BTOEvalOptions :: struct {
	ast:     ^BTOAST,
	imports: IRModules,
	eval:    EvalOptions,
}

BTOEval :: struct {
	ctx:       ^Context,
	ast:       ^BTOAST,
	imports:   IRModules,
	home:      IRModule,  // private IR module built for 'const fn' evaluation
	build:     ^BTOBuild, // builder into 'home'
	module:    IRModule,
	evaluator: Eval,
	builder:   IRBuilder,
	linker:    Linker,
	scratch:   ^Arena,
	linked:    Bool,
}

@(default_calling_convention="c", link_prefix="skd_")
foreign lib {
	@(link_name="bto_eval_init")
	bto_eval_init        :: proc(options: ^BTOEvalOptions, eval: ^BTOEval, ctx: ^Context) ---
	@(link_name="bto_eval_fini")
	bto_eval_fini        :: proc(eval: ^BTOEval) ---
	@(link_name="bto_eval_acquire")
	bto_eval_acquire     :: proc(eval: ^BTOEval) ---
	@(link_name="bto_eval_release")
	bto_eval_release     :: proc(eval: ^BTOEval) ---
	@(link_name="bto_eval_has")
	bto_eval_has         :: proc(eval: ^BTOEval, fn: ^BTOASTNode, id: ^Uint32) -> Bool ---
	@(link_name="bto_eval_build")
	bto_eval_build       :: proc(eval: ^BTOEval, fns: BTOASTNodes) -> Status ---
	@(link_name="bto_eval_instance_of")
	bto_eval_instance_of :: proc(eval: ^BTOEval, call: ^BTOASTNode) -> ^Type ---
	@(link_name="bto_eval_call")
	bto_eval_call        :: proc(eval: ^BTOEval, function: Uint32, instance: ^Type, args: ^Const, result: ^Const, from: Location) -> Status ---
}

