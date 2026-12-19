/*
   +----------------------------------------------------------------------+
   | Zend Engine                                                          |
   +----------------------------------------------------------------------+
   | This source file is subject to version 2.00 of the Zend license,     |
   | that is bundled with this package in the file LICENSE, and is        |
   | available through the world-wide-web at the following url:           |
   | http://www.zend.com/license/2_00.txt.                                |
   | If you did not receive a copy of the Zend license and are unable to  |
   | obtain it through the world-wide-web, please send a note to          |
   | license@zend.com so we can mail you a copy immediately.              |
   +----------------------------------------------------------------------+
   | Authors: Levi Morrison <morrison.levi@gmail.com>                     |
   +----------------------------------------------------------------------+
*/

/* The machine-word atomics of Zend/zend_atomic.h of later PHP versions, which OPcache publishes its
 * shared hash entries with (without the zend_atomic_bool API, which PHP 5.6 does not use). */

#ifndef ZEND_ATOMIC_H
#define ZEND_ATOMIC_H

#include "zend.h"

#include <stdint.h>

#ifndef __has_feature
# define __has_feature(x) 0
#endif

#define ZEND_GCC_PREREQ(x, y) \
	((__GNUC__ == (x) && __GNUC_MINOR__ >= (y)) || (__GNUC__ > (x)))

/* Builtins are used to avoid library linkage */
#if __has_feature(c_atomic) && defined(__clang__)
#define	HAVE_C11_ATOMICS 1
#elif ZEND_GCC_PREREQ(4, 7)
#define	HAVE_GNUC_ATOMICS 1
#elif defined(__GNUC__)
#define	HAVE_SYNC_ATOMICS 1
#elif !defined(ZEND_WIN32)
#define HAVE_NO_ATOMICS 1
#endif

#undef ZEND_GCC_PREREQ

BEGIN_EXTERN_C()

#if defined(HAVE_C11_ATOMICS)
# define ZEND_ATOMIC_FENCE_RELEASE() __c11_atomic_thread_fence(__ATOMIC_RELEASE)
# define ZEND_ATOMIC_FENCE_ACQUIRE() __c11_atomic_thread_fence(__ATOMIC_ACQUIRE)
#elif defined(HAVE_GNUC_ATOMICS)
# define ZEND_ATOMIC_FENCE_RELEASE() __atomic_thread_fence(__ATOMIC_RELEASE)
# define ZEND_ATOMIC_FENCE_ACQUIRE() __atomic_thread_fence(__ATOMIC_ACQUIRE)
#elif defined(HAVE_SYNC_ATOMICS)
# define ZEND_ATOMIC_FENCE_RELEASE() __sync_synchronize()
# define ZEND_ATOMIC_FENCE_ACQUIRE() __sync_synchronize()
#elif defined(ZEND_WIN32)
# define ZEND_ATOMIC_FENCE_RELEASE() MemoryBarrier()
# define ZEND_ATOMIC_FENCE_ACQUIRE() MemoryBarrier()
#else
# define ZEND_ATOMIC_FENCE_RELEASE() ((void)0)
# define ZEND_ATOMIC_FENCE_ACQUIRE() ((void)0)
#endif

/* Naturally aligned machine-word atomics. Loads must not use a
 * read-modify-write operation: the storage may be mapped read-only. */
static zend_always_inline uintptr_t zend_atomic_load_acquire_uintptr(const uintptr_t *ptr)
{
#if defined(HAVE_GNUC_ATOMICS) || defined(HAVE_C11_ATOMICS)
	return __atomic_load_n(ptr, __ATOMIC_ACQUIRE);
#else
	uintptr_t value = *(const volatile uintptr_t *)ptr;
	ZEND_ATOMIC_FENCE_ACQUIRE();
	return value;
#endif
}

static zend_always_inline void zend_atomic_store_release_uintptr(uintptr_t *ptr, uintptr_t value)
{
#if defined(HAVE_GNUC_ATOMICS) || defined(HAVE_C11_ATOMICS)
	__atomic_store_n(ptr, value, __ATOMIC_RELEASE);
#else
	ZEND_ATOMIC_FENCE_RELEASE();
	*(volatile uintptr_t *)ptr = value;
#endif
}

END_EXTERN_C()

#endif
