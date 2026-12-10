#include <stdbool.h>

bool apply(char op, double x, double y, double *z)
{
    switch (op) {
    case '+': *z = x + y; break;
    case '-': *z = x - y; break;
    case '*': *z = x * y; break;
    case '/': *z = x / y; break;
    default:  return false;  /* unknown operator */
    }
    return true;
}
