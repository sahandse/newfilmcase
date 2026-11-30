import React from 'react';
import {Slot} from '@radix-ui/react-slot';
import {cva} from 'class-variance-authority';
import {clsx} from 'clsx';
// shadcn/ui composition pattern, implemented against Filmcase design tokens.
const variants=cva('button',{variants:{variant:{default:'button-primary',secondary:'button-secondary',ghost:'button-ghost',danger:'button-danger'}} ,defaultVariants:{variant:'default'}});
export const Button=React.forwardRef(function Button({className,variant,asChild=false,...props},ref){const Comp=asChild?Slot:'button';return <Comp ref={ref} className={clsx(variants({variant}),className)} {...props}/>});
