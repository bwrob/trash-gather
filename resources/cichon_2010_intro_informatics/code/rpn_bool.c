#include <stdio.h>

enum { STACK_MAX = 64 };

typedef struct {
    int data[STACK_MAX];
    int top;                /* number of elements */
} Stack;

static int push(Stack *s, int x)
{
    if (s->top >= STACK_MAX)
        return -1;          /* overflow */
    s->data[s->top++] = x;
    return 0;
}

static int pop(Stack *s, int *x)
{
    if (s->top <= 0)
        return -1;          /* underflow */
    *x = s->data[--s->top];
    return 0;
}

/* Evaluate a postfix Boolean formula over variables
   p..t (values in v[0..4]); + is OR, * is AND, - is
   NOT.  Returns 0/1, or -1 on a malformed formula. */
int eval_rpn(const char *f, const int v[5])
{
    Stack s = {.top = 0};
    for (; *f != '\0'; f++) {
        int a, b, ok = 0;
        if (*f >= 'p' && *f <= 't')
            ok = push(&s, v[*f - 'p']);
        else if (*f == '+' || *f == '*')
            ok = (pop(&s, &a) || pop(&s, &b))
                     ? -1
                     : push(&s, *f == '+' ? (a | b)
                                          : (a & b));
        else if (*f == '-')
            ok = pop(&s, &a) ? -1 : push(&s, !a);
        else
            return -1;
        if (ok != 0)
            return -1;
    }
    int r;
    return (pop(&s, &r) == 0 && s.top == 0) ? r : -1;
}

int main(void)
{
    const char *f = "pq-+";              /* p OR NOT q */
    for (int p = 0; p < 2; p++)
        for (int q = 0; q < 2; q++) {
            int v[5] = {p, q, 0, 0, 0};
            printf("%d %d | %d\n", p, q, eval_rpn(f, v));
        }
    return 0;
}
