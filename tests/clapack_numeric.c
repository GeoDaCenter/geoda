/* Exercise GeoDa's f2c integer ABI, wrapped BLAS and SMACOF entry points.
 * Check actual values in Release builds, where assert() would be disabled. */
#include "Algorithms/smacof.h"
#include "Regression/blaswrap.h"
#include "Regression/f2c.h"
typedef f2c_complex complex;
#include "Regression/clapack.h"

extern doublereal ddot_(integer *, doublereal *, integer *, doublereal *, integer *);

#define CHECK(expr) do { if (!(expr)) { \
    fprintf(stderr, "CLAPACK check failed at line %d: %s\n", __LINE__, #expr); \
    return 1; \
} } while (0)

static int near_value(double x, double expected) {
    return fabs(x - expected) < 1e-10;
}

int main(void) {
    integer one = 1, two = 2, info = -1, pivots[2] = {-1, -1}, lwork = 128;
    double work[128], values[2], unused[1];
    const int n = 2, nrhs = 1;

    /* Column-major system with a row exchange. Catch a partial-width
     * write to INFO or IPIV even on machines where small inputs fit. */
    double a[] = {0, 2, 1, 1}, b[] = {3, 7};
    dgesv_(&two, &one, a, &two, pivots, b, &two, &info);
    CHECK(info == 0 && pivots[0] == 2 && pivots[1] == 2);
    CHECK(near_value(b[0], 2) && near_value(b[1], 3));
    CHECK(near_value(ddot_(&two, b, &one, b, &one), 13));

    double diagonal[] = {3, 0, 0, 4};
    dgesvd_("N", "N", &two, &two, diagonal, &two, values, unused, &one,
            unused, &one, work, &lwork, &info);
    CHECK(info == 0 && near_value(values[0], 4) && near_value(values[1], 3));

    double packed[] = {2, 1, 2};
    dspev_("N", "U", &two, packed, values, unused, &one, work, &info);
    CHECK(info == 0 && near_value(values[0], 1) && near_value(values[1], 3));

    double rotation[] = {0, 1, -1, 0}, imag[2];
    dgeev_("N", "N", &two, rotation, &two, values, imag, unused, &one,
           unused, &one, work, &lwork, &info);
    CHECK(info == 0 && near_value(values[0], 0) && near_value(values[1], 0));
    CHECK(near_value(imag[0], 1) && near_value(imag[1], -1));

    double spd[] = {2, 1, 1, 2}, rhs[] = {4, 5};
    dposv(&n, &nrhs, spd, rhs);
    CHECK(near_value(rhs[0], 1) && near_value(rhs[1], 2));
    double symmetric[] = {2, 1, 1, 2};
    dsyevd(&n, symmetric, values);
    CHECK(near_value(values[0], 1) && near_value(values[1], 3));

    double q[] = {3, 4, 1, 0};
    dortho(&n, &n, q);
    CHECK(near_value(fabs(q[0]), 0.6) && near_value(fabs(q[1]), 0.8));
    CHECK(near_value(q[0]*q[2] + q[1]*q[3], 0));
    CHECK(near_value(q[2]*q[2] + q[3]*q[3], 1));
    printf("CLAPACK solve, BLAS, SVD, eigenvalue and QR checks passed (%zu-byte integers)\n",
           sizeof(integer));
    return 0;
}
