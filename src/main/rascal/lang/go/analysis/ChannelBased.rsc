module lang::go::analysis::ChannelBased

import lang::go::ast::AbstractSyntax;
import lang::go::ast::System;
import lang::go::util::Utils;

import Set;

import Node;

public data Capacity = capacityNotProvided() | capacityProvided(Expr e);

alias ChannelMakes = rel[loc callLocation, Expr channelType, Capacity cap];

public ChannelMakes findChannelMakes(System pt) {
    callsWithCapacity = { < c.at, unsetRec(ct), capacityProvided(unsetRec(cap)) > 
        | /c:callExpr(ident("make"),[ct:chanType(_,_),Expr cap],_) := pt };
    callsWithoutCapacity = { < c.at, unsetRec(ct), capacityNotProvided() > 
        | /c:callExpr(ident("make"),[ct:chanType(_,_)],_) := pt };
    return callsWithCapacity + callsWithoutCapacity;
}



alias ContextTypes = rel[loc contextLocation, Expr contextType];

alias ContextCalls = rel[loc callLocation, Expr contextCall];

alias ContextDoneReceives = rel[loc receiveLocation, Expr contextExpression];

alias ContextSelectDoneReceives = rel[loc selectLocation, loc receiveLocation, Expr contextExpression];


public ContextTypes findContextTypes(System pt) {
    return { 
        < ctx.at, unsetRec(ctx) >
        | /ctx:selectorExpr(ident("context"), "Context") := pt };
}

public ContextCalls findBackgroundContextCalls(System pt) {
    return {
        <call.at, unsetRec(call)>
        | /call:callExpr(selectorExpr(ident("context"), "Background"), [], _ ) := pt };
}

public ContextCalls findTODOContextCalls(System pt) {
    return {
        < call.at, unsetRec(call) >
        | /call:callExpr(selectorExpr(ident("context"), "TODO"), [], _ ) := pt };
}

public ContextCalls findContextWithCancelCalls(System pt) {
    return {
        < call.at, unsetRec(call) >
        | /call:callExpr(selectorExpr(ident("context"), "WithCancel"), [_], _ ) := pt };

}

public ContextCalls findTimeoutContextCalls(System pt) {
    return {
        < call.at, unsetRec(call) > 
        | /call:callExpr( selectorExpr(ident("context"), "WithTimeout"), [_, _], _) := pt };
    
}

public ContextCalls findContextWithDeadlineCalls(System pt) {
    return {
        < call.at, unsetRec(call) > 
        | /call:callExpr( selectorExpr(ident("context"), "WithDeadline"), [_, _], _) := pt };
}




public ContextDoneReceives findContextDoneReceives(System pt) {
    return {
        <receive.at, unsetRec(contextExpression)>
        | /receive:unaryExpr(
            callExpr(
                selectorExpr( Expr contextExpression, "Done"), [], _ ), arrow() ) := pt };
}




//Move to detecting done() inside selects

public ContextSelectDoneReceives findContextSelectDoneReceives(System pt) {
    return {
        <selection.at, receive.at, unsetRec(contextExpression)>
        | /selection:selectStmt(_) := pt,
          /receive:unaryExpr(
            callExpr(
                selectorExpr(Expr contextExpression, "Done"), [], _ ), arrow() ) := selection
    };
}



// Groups the detected context feature locations and AST expressions into one result.
public data ContextFeatureSummary = contextFeatureSummary(
    ContextTypes contextTypes,
    ContextCalls backgroundCalls,
    ContextCalls todoCalls,
    ContextCalls withCancelCalls,
    ContextCalls withTimeoutCalls,
    ContextCalls withDeadlineCalls,
    ContextDoneReceives doneReceives,
    ContextSelectDoneReceives selectDoneReceives

);


public ContextFeatureSummary computeContextFeatureSummary(System pt) {
    return contextFeatureSummary (
        findContextTypes(pt),
        findBackgroundContextCalls(pt),
        findTODOContextCalls(pt),
        findContextWithCancelCalls(pt),
        findTimeoutContextCalls(pt),
        findContextWithDeadlineCalls(pt),
        findContextDoneReceives(pt),
        findContextSelectDoneReceives(pt)

    );
}


public data ContextFeatureCounts = contextFeatureCounts(
    int contextTypes,
    int backgroundCalls,
    int todoCalls,
    int withCancelCalls,
    int withTimeoutCalls,
    int withDeadlineCalls,
    int doneReceiveCount,
    int selectDoneReceiveCount

);

public ContextFeatureCounts computeContextFeatureCounts(ContextFeatureSummary cs) {
    return contextFeatureCounts(
        size(cs.contextTypes),
        size(cs.backgroundCalls),
        size(cs.todoCalls),
        size(cs.withCancelCalls),
        size(cs.withTimeoutCalls),
        size(cs.withDeadlineCalls),
        size(cs.doneReceives),
        size(cs.selectDoneReceives)
    );


}


