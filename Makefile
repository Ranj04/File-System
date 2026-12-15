# File: Standard Makefile for CSC415
#
# Description - This make file should be used for all your projects
# It should be modified as needed for each homework
#
# ROOTNAME should be set you your lastname_firstname_HW.  Except for
# and group projects, this will not change throughout the semester
#
# HW should be set to the assignment number (i.e. 1, 2, 3, etc.)
#
# FOPTION can be set to blank (nothing) or to any thing starting with an 
# underscore (_).  This is the suffix of your file name.
#
# With these three options above set your filename for your homework
# assignment will look like:  bierman_robert_HW1_main.c 
#
# RUNOPTIONS can be set to default values you want passed into the program
# this can also be overridden on the command line
#
# OBJ - You can append to this line for additional files necessary for
# your program, but only when you have multiple files.  Follow the convention
# but hard code the suffix as needed.
#
# To Use the Makefile - Edit as above
# then from the command line run:  make
# That command will build your program, and the program will be named the same
# as your main c file without an extension.
#
# You can then execute from the command line: make run
# This will actually run your program
#
# Using the command: make clean
# will delete the executable and any object files in your directory.
#


ROOTNAME=fsshell
HW=
FOPTION=
RUNOPTIONS=SampleVolume 10000000 512
CC=gcc
CFLAGS= -g -Wall -I.
LIBS =pthread
DEPS = 
# Add any additional objects to this list
ADDOBJ= fsInit.o createDirectory.o freeSpace.o mfs.o b_io.o

# The block driver (fsLow) ships only as prebuilt Linux ELF objects with no
# source: fsLow.o for x86-64 and fsLowM1.o for 64-bit ARM. Linking therefore
# only works on Linux. On macOS or Windows, build in Docker (see README).
OS = $(shell uname -s)
ARCH = $(shell uname -m)

ifneq (,$(filter aarch64 arm64,$(ARCH)))
	ARCHOBJ=fsLowM1.o
else
	ARCHOBJ=fsLow.o
endif

OBJ = $(ROOTNAME)$(HW)$(FOPTION).o $(ADDOBJ) $(ARCHOBJ)

.PHONY: all clean run vrun check-os

all: $(ROOTNAME)$(HW)$(FOPTION)

check-os:
ifneq ($(OS),Linux)
	@echo "fsshell links against prebuilt Linux objects (fsLow.o / fsLowM1.o)" >&2
	@echo "and cannot be built on $(OS). Use Linux or Docker, see README." >&2
	@exit 1
endif

%.o: %.c $(DEPS)
	$(CC) -c -o $@ $< $(CFLAGS) 

$(ROOTNAME)$(HW)$(FOPTION): check-os $(OBJ)
	$(CC) -o $@ $(OBJ) $(CFLAGS) -lm -l readline -l $(LIBS)

clean:
	rm -f $(ROOTNAME)$(HW)$(FOPTION).o $(ADDOBJ) $(ROOTNAME)$(HW)$(FOPTION)

run: $(ROOTNAME)$(HW)$(FOPTION)
	./$(ROOTNAME)$(HW)$(FOPTION) $(RUNOPTIONS)

vrun: $(ROOTNAME)$(HW)$(FOPTION)
	valgrind ./$(ROOTNAME)$(HW)$(FOPTION) $(RUNOPTIONS)
