# Student Grade Management System
# MIPS Assembly - runs in MARS / SPIM
#
# Registers used everywhere:
#   $s0 = number of students stored
#   $s1 = menu choice

.data
ids:        .space 40          # 10 student IDs  (10 x 4 bytes)
scores:     .space 40          # 10 scores       (10 x 4 bytes)

line:       .asciiz "\n================================\n"
title:      .asciiz " STUDENT GRADE MANAGEMENT SYSTEM"
menu:       .asciiz "\n1. Enter Student Records\n2. Display All Students\n3. Calculate Class Average\n4. Find Highest Score\n5. Exit\n\nEnter your choice: "
badChoice:  .asciiz "Invalid choice. Try again.\n"

askCount:   .asciiz "\nHow many students (1-10)? "
badCount:   .asciiz "Please enter a number from 1 to 10.\n"
stuLabel:   .asciiz "\nStudent "
askId:      .asciiz "\n  Enter ID: "
askScore:   .asciiz "  Enter score (0-100): "
badScore:   .asciiz "  Score must be between 0 and 100.\n"
saved:      .asciiz "\nRecords saved.\n"

noRecords:  .asciiz "\nNo records yet. Choose option 1 first.\n"
header:     .asciiz "\nID\tScore\tGrade\n"
tab:        .asciiz "\t"
newline:    .asciiz "\n"

avgMsg:     .asciiz "\nClass Average: "
dot:        .asciiz "."
highMsg:    .asciiz "\nHighest Score\n  Student ID: "
highScore:  .asciiz "\n  Score: "
bye:        .asciiz "\nGoodbye!\n"

.text
.globl main

# ---------------- MAIN MENU ----------------
main:
    addi $s0, $zero, 0          # no students yet

menu_loop:
    li   $v0, 4                 # print header + menu
    la   $a0, line
    syscall
    la   $a0, title
    syscall
    la   $a0, line
    syscall
    la   $a0, menu
    syscall

    li   $v0, 5                 # read choice
    syscall
    move $s1, $v0

    beq  $s1, 1, opt1
    beq  $s1, 2, opt2
    beq  $s1, 3, opt3
    beq  $s1, 4, opt4
    beq  $s1, 5, exit

    li   $v0, 4                 # anything else is invalid
    la   $a0, badChoice
    syscall
    j    menu_loop

opt1:
    jal  enter_records
    j    menu_loop
opt2:
    jal  display_all
    j    menu_loop
opt3:
    jal  calc_average
    j    menu_loop
opt4:
    jal  find_highest
    j    menu_loop

exit:
    li   $v0, 4
    la   $a0, bye
    syscall
    li   $v0, 10                # end program
    syscall


# ---------------- OPTION 1: ENTER RECORDS ----------------
enter_records:
ask_count:
    li   $v0, 4
    la   $a0, askCount
    syscall
    li   $v0, 5
    syscall
    move $t0, $v0               # $t0 = how many

    blt  $t0, 1, count_bad      # must be 1..10
    bgt  $t0, 10, count_bad
    j    count_ok
count_bad:
    li   $v0, 4
    la   $a0, badCount
    syscall
    j    ask_count

count_ok:
    add  $s0, $t0, $zero        # save count
    addi $t1, $zero, 0          # i = 0
    la   $t2, ids               # pointer to ids
    la   $t3, scores            # pointer to scores

enter_loop:
    beq  $t1, $s0, enter_done   # stop when i == count

    li   $v0, 4                 # "Student i+1"
    la   $a0, stuLabel
    syscall
    li   $v0, 1
    addi $a0, $t1, 1
    syscall

    li   $v0, 4                 # read ID
    la   $a0, askId
    syscall
    li   $v0, 5
    syscall
    sw   $v0, 0($t2)            # ids[i] = ID

ask_score:
    li   $v0, 4                 # read score
    la   $a0, askScore
    syscall
    li   $v0, 5
    syscall
    move $t4, $v0

    blt  $t4, $zero, score_bad  # must be 0..100
    bgt  $t4, 100, score_bad
    sw   $t4, 0($t3)            # scores[i] = score

    addi $t1, $t1, 1            # i++
    addi $t2, $t2, 4            # next ID slot
    addi $t3, $t3, 4            # next score slot
    j    enter_loop

score_bad:
    li   $v0, 4
    la   $a0, badScore
    syscall
    j    ask_score

enter_done:
    li   $v0, 4
    la   $a0, saved
    syscall
    jr   $ra


# ---------------- OPTION 2: DISPLAY ALL ----------------
display_all:
    addi $sp, $sp, -4           # save $ra (we call get_grade)
    sw   $ra, 0($sp)

    beq  $s0, $zero, disp_empty

    li   $v0, 4
    la   $a0, header
    syscall

    addi $t1, $zero, 0          # i = 0
    la   $t2, ids
    la   $t3, scores

disp_loop:
    sub  $t7, $s0, $t1          # students left = count - i
    beq  $t7, $zero, disp_done

    li   $v0, 1                 # print ID
    lw   $a0, 0($t2)
    syscall
    li   $v0, 4
    la   $a0, tab
    syscall

    li   $v0, 1                 # print score
    lw   $a0, 0($t3)
    syscall
    li   $v0, 4
    la   $a0, tab
    syscall

    lw   $a0, 0($t3)            # pass score to get_grade
    jal  get_grade              # $v0 = letter
    move $a0, $v0
    li   $v0, 11                # print letter
    syscall

    li   $v0, 4
    la   $a0, newline
    syscall

    addi $t1, $t1, 1
    addi $t2, $t2, 4
    addi $t3, $t3, 4
    j    disp_loop

disp_empty:
    li   $v0, 4
    la   $a0, noRecords
    syscall

disp_done:
    lw   $ra, 0($sp)            # restore $ra
    addi $sp, $sp, 4
    jr   $ra


# ---------------- GET GRADE ----------------
# input:  $a0 = score
# output: $v0 = letter grade
get_grade:
    li   $v0, 70                # 'F'
    blt  $a0, 60, grade_done
    li   $v0, 68                # 'D'
    blt  $a0, 70, grade_done
    li   $v0, 67                # 'C'
    blt  $a0, 80, grade_done
    li   $v0, 66                # 'B'
    blt  $a0, 90, grade_done
    li   $v0, 65                # 'A'
grade_done:
    jr   $ra


# ---------------- OPTION 3: CLASS AVERAGE ----------------
calc_average:
    bne  $s0, $zero, avg_start
    li   $v0, 4
    la   $a0, noRecords
    syscall
    jr   $ra

avg_start:
    addi $t0, $zero, 0          # total = 0
    addi $t1, $zero, 0          # i = 0
    la   $t3, scores

avg_loop:
    beq  $t1, $s0, avg_show
    lw   $t4, 0($t3)
    add  $t0, $t0, $t4          # total += score
    addi $t1, $t1, 1
    addi $t3, $t3, 4
    j    avg_loop

avg_show:
    div  $t0, $s0               # total / count
    mflo $t5                    # whole part
    mfhi $t6                    # remainder

    mul  $t6, $t6, 10           # one decimal digit
    div  $t6, $s0
    mflo $t6

    li   $v0, 4
    la   $a0, avgMsg
    syscall
    li   $v0, 1
    move $a0, $t5
    syscall
    li   $v0, 4
    la   $a0, dot
    syscall
    li   $v0, 1
    move $a0, $t6
    syscall
    li   $v0, 4
    la   $a0, newline
    syscall
    jr   $ra


# ---------------- OPTION 4: HIGHEST SCORE ----------------
find_highest:
    bne  $s0, $zero, high_start
    li   $v0, 4
    la   $a0, noRecords
    syscall
    jr   $ra

high_start:
    addi $t5, $zero, -1         # best score = -1
    addi $t4, $zero, 0          # best ID
    addi $t1, $zero, 0          # i = 0
    la   $t2, ids
    la   $t3, scores

high_loop:
    beq  $t1, $s0, high_show
    lw   $t6, 0($t3)            # current score
    bgt  $t6, $t5, new_best     # bigger? update best
    j    high_next
new_best:
    move $t5, $t6
    lw   $t4, 0($t2)
high_next:
    addi $t1, $t1, 1
    addi $t2, $t2, 4
    addi $t3, $t3, 4
    j    high_loop

high_show:
    li   $v0, 4
    la   $a0, highMsg
    syscall
    li   $v0, 1
    move $a0, $t4
    syscall
    li   $v0, 4
    la   $a0, highScore
    syscall
    li   $v0, 1
    move $a0, $t5
    syscall
    li   $v0, 4
    la   $a0, newline
    syscall
    jr   $ra
