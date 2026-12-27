/*
 * SPDX-FileCopyrightText: Copyright (c) 2026 Christoph Jans <jans.christoph@gmail.com>
 *
 * SPDX-License-Identifier: Apache-2.0
 */
#define _POSIX_C_SOURCE 200809L
#include <dirent.h>
#include <fcntl.h>
#include <limits.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#ifndef PATH_MAX
#define PATH_MAX 4096
#endif

static int website_fd = -1;
static DIR *template_dir;

static int resolve_exe_rel(const char *rel_path, char *out, size_t cap)
{
	if (!rel_path || !rel_path[0]) {
		return -1;
	}
	char exe[PATH_MAX];
	ssize_t len = readlink("/proc/self/exe", exe, sizeof(exe) - 1);
	if (len <= 0) {
		return -1;
	}
	exe[len] = '\0';
	char *slash = strrchr(exe, '/');
	if (!slash) {
		return -1;
	}
	size_t dir_len = (size_t)(slash - exe);
	size_t rel_len = strlen(rel_path);
	if (dir_len + 1 + rel_len + 1 > cap) {
		return -1;
	}
	memcpy(out, exe, dir_len);
	out[dir_len] = '/';
	memcpy(out + dir_len + 1, rel_path, rel_len + 1);
	return 0;
}

int desk_hub_host_templates_open(const char *path, const char *rel_path)
{
	char bundled[PATH_MAX];
	template_dir = NULL;
	if (resolve_exe_rel(rel_path, bundled, sizeof(bundled)) == 0) {
		template_dir = opendir(bundled);
	}
	if (!template_dir && path) {
		template_dir = opendir(path);
	}
	return template_dir ? 0 : -1;
}

int desk_hub_host_templates_next(char *name, unsigned int capacity)
{
	struct dirent *entry;
	while ((entry = readdir(template_dir))) {
		size_t n = strlen(entry->d_name);
		bool ok = (n > 4 && !strcmp(entry->d_name + n - 4, ".lua")) ||
			  (n > 3 && !strcmp(entry->d_name + n - 3, ".md"));
		if (ok && n < capacity) {
			memcpy(name, entry->d_name, n + 1);
			return 1;
		}
	}
	return 0;
}

int desk_hub_host_template_open(const char *name)
{
	website_fd = openat(dirfd(template_dir), name, O_RDONLY);
	return website_fd < 0 ? -1 : 0;
}

void desk_hub_host_templates_close(void)
{
	if (template_dir) {
		closedir(template_dir);
	}
	template_dir = NULL;
}

int desk_hub_host_website_open(const char *path, const char *rel_path)
{
	char bundled[PATH_MAX];
	website_fd = -1;
	if (resolve_exe_rel(rel_path, bundled, sizeof(bundled)) == 0) {
		website_fd = open(bundled, O_RDONLY);
	}
	if (website_fd < 0 && path) {
		website_fd = open(path, O_RDONLY);
	}
	return website_fd < 0 ? -1 : 0;
}

int desk_hub_host_website_read(void *buf, unsigned int size)
{
	ssize_t n = read(website_fd, buf, size);
	return n < 0 ? -1 : (int)n;
}

void desk_hub_host_website_close(void)
{
	if (website_fd >= 0) {
		close(website_fd);
		website_fd = -1;
	}
}
