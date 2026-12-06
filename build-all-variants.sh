#! /bin/bash

if [[ x$1 == x ]]; then
    echo "Usage: $0 <intrajace-version-tag> [comma-separated-extra-flags]"
    exit 1
fi

EXTRA_FLAGS""
if [[ x$2 != x ]]; then
    EXTRA_FLAGS="-PjastAddOptions=$2"
    echo "Extra options: ${EXTRA_FLAGS}"
fi

VTAG=$1

function mv_with_name_from_props() {
    JARFILE=$1
    TEMPFILE=$(mktemp)
    java -jar ${JARFILE} -buildinfo > ${TEMPFILE}
    EV=$(grep circularEvaluator ${TEMPFILE} | awk '{print $3}')
    PDC=$(grep pendingDependenciesCounting ${TEMPFILE} | awk '{print ($3 == "true")}')
    CC=$(grep cacheCycle ${TEMPFILE} | awk '{print ($3 == "true")}')
    DNC=$(grep dnc ${TEMPFILE} | awk '{print ($3 == "true")}')
    BC=$(grep boxedCaches ${TEMPFILE} | awk '{print ($3 == "true")}')
    AIT=$(grep attributeIndexType ${TEMPFILE} | awk '{print ($3 == "true")}')
    if [[ x${EV} == xTarjanOnStack ]]; then
        EV="${EV}_${AIT}"
    fi
    OUTJAR=intrajace-${VTAG}-${EV}-DNC${DNC}-CC${CC}-PDC${PDC}-BC${BC:-0}.jar
    cp ${JARFILE} ${OUTJAR}
    printf "==== created: \033[32m%s\033[0m\n" ${OUTJAR}
    mv ${JARFILE} ${OUTJAR}
    rm ${TEMPFILE}
}

# DNC variants
for e in RelaxedStacked TarjanOnStack; do
    for c in true false; do
        for p in "" "-PpendingDependenciesCounting=true"; do
            echo BUILD: ./gradlew clean jar -PcircularEvaluator=${e} -PcacheCycle=${c} $p test
            ./gradlew clean jar ${EXTRA_FLAGS} -PcircularEvaluator=${e} -PcacheCycle=${c} $p test || exit 1
            mv_with_name_from_props intraj.jar
        done
    done
done
# non-DNC variants
for e in BasicStacked TarjanOnStack; do
    for c in true false; do
        for p in "" "-PpendingDependenciesCounting=true"; do
            echo BUILD: ./gradlew clean jar -PnoDNC=true -PcircularEvaluator=${e} -PcacheCycle=${c} $p test
            ./gradlew clean jar ${EXTRA_FLAGS} -PnoDNC=true -PcircularEvaluator=${e} -PcacheCycle=${c} $p test || exit 1
            mv_with_name_from_props intraj.jar
        done
    done
done
